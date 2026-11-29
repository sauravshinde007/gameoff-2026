class_name StoryDirector
extends Node
## Applies one story day (StoryDayData) on top of the simulator: shift hours, tuning, task list
## and desk note, closed rooms, hidden computer tabs. It holds no simulator logic of its own.
## Keep this node the FIRST child of the main scene so it enters the tree before the simulator
## nodes read their data. Untick `enabled` to run the plain simulator shift (debug).

const DEFAULT_SHIFT: ShiftData = preload("res://data/shift/night_shift.tres")
const DEFAULT_TUNING: SimTuning = preload("res://data/sim/sim_tuning.tres")
const DEFAULT_TASKS: TaskDatabase = preload("res://data/tasks/night_tasks.tres")
const DEFAULT_EVENTS: EventDatabase = preload("res://data/events/night_events.tres")
## Set when the call named by StoryDayData.guests_wait_for_event ends.
const FLAG_GUESTS_OPEN: StringName = &"story_guests_open"
## Never set: keeps the random guest timer off on days with random_guests_on_idle_only.
const FLAG_RANDOM_GUESTS: StringName = &"story_random_guests"
const PADLOCK_SCENE: PackedScene = preload("res://scenes/props/story/room_padlock.tscn")

## The scare is over and the screen is black: main.gd shows the end screen.
signal closing_finished

const GRAY_WALK_SPEED: float = 1.6
const CHECK_TASK_ID: StringName = &"check_noise"
## The scare is over; Amy has control and the day ends at the gate.
signal scare_finished

@export var enabled: bool = true
@export var day: StoryDayData

var _applied: bool = false
## Hint kinds already shown this run.
var _seen_hints: Dictionary[StringName, bool] = {}
## StoryGuestData id -> the Guest node once they have walked in.
## (Untyped: a guest node is freed when they leave, and a freed Guest cannot be assigned to a typed var.)
var _story_guests: Dictionary = {}
## StoryGuestData id -> their GuestRecord (lives on after the node is gone).
var _story_records: Dictionary[StringName, GuestRecord] = {}
## StoryGuestData id -> the reservation made when their booking call ended.
var _bookings: Dictionary[StringName, String] = {}
## StoryGuestData id -> arrival minute moved forward by an idle gap.
var _arrival_override: Dictionary[StringName, int] = {}
## StoryGuestData id -> their check-out walk has been started.
var _checkout_started: Dictionary[StringName, bool] = {}
## Banter exchanges already used today (index into day.banter).
var _used_banter: Dictionary[int, bool] = {}
var _idle_minutes: int = 0
var _last_minute: int = -1
## Room id -> last status seen, to tell a check-out and a cleaning apart.
var _last_status: Dictionary[int, int] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _closing_active: bool = false
var _closing_started: bool = false
var _awaiting_gate: bool = false
var _noise_spot: Interactable
var _noise_door: Door
## The day's beats node (StoryDayData.beats_scene), or null.
var _beats: Node
## Index into day.request_minutes of the next scripted request.
var _next_request: int = 0
var _outro_playing: bool = false


func _enter_tree() -> void:
	if not enabled:
		return
	var saved: Dictionary = {}
	if SaveGame.requested_day > 0 and SaveGame.DAYS.has(SaveGame.requested_day):
		saved = SaveGame.load_save()
		day = load(SaveGame.DAYS[SaveGame.requested_day]) as StoryDayData
		SaveGame.current_day = SaveGame.requested_day
	else:
		SaveGame.current_day = 0
	SaveGame.requested_day = 0
	if day == null:
		return
	_applied = true
	add_to_group(&"story_director")
	ShiftManager.data = day.shift
	ShiftManager.reset()
	TaskManager.load_tasks(day.tasks)
	GuestManager.tuning = day.tuning
	if not day.starting_guests.is_empty():
		# The day's own overnight guests replace the database defaults (records rebuilt to match).
		RoomManager.set_start_state(day.starting_guests)
		GuestManager.reset()
	if day.events != null:
		EventManager.database = day.events
		EventManager.reset()
	_set_tuning(get_parent().get_node_or_null("Simulator"), day.tuning)
	if day.guests_wait_for_event != &"":
		for n: Node in ["Simulator/GuestSpawner", "Simulator/ShiftDirector"].map(get_parent().get_node_or_null):
			if n != null:
				n.set("wait_for_flag", FLAG_GUESTS_OPEN)
	var spawner: Node = get_parent().get_node_or_null("Simulator/GuestSpawner")
	if spawner != null and day.random_guests_on_idle_only:
		spawner.set("wait_for_flag", FLAG_RANDOM_GUESTS)
	if spawner != null and not day.scripted_guest_enabled:
		spawner.set("spawn_scripted_guest", false)
		RoomManager.cancel_reservation(String(spawner.get("scripted_reservation_id")))
	if not saved.is_empty() and int(saved["next_day"]) == day.day_number:
		# Continue: money and story flags carry over from the saved day. (A debug jump to a day
		# the save does not lead to starts clean, so a later day's flags never leak in.)
		EconomyManager.restore_balance(int(saved["balance"]))
		EventManager.restore_flags(saved["flags"])
	_apply_world.call_deferred()


func _exit_tree() -> void:
	if not _applied:
		return
	_applied = false
	ShiftManager.data = DEFAULT_SHIFT
	ShiftManager.reset()
	TaskManager.load_tasks(DEFAULT_TASKS)
	GuestManager.tuning = DEFAULT_TUNING
	EventManager.database = DEFAULT_EVENTS
	EventManager.reset()


## Every simulator node that carries a `tuning` resource gets the day's copy.
func _set_tuning(root: Node, tuning: SimTuning) -> void:
	if root == null:
		return
	for node: Node in root.find_children("*", "", true, false):
		if "tuning" in node:
			node.set("tuning", tuning)


## World changes wait until every node has run _ready.
func _apply_world() -> void:
	var phone: Telephone = get_tree().get_first_node_in_group(&"telephone") as Telephone
	if phone != null:
		phone.call_ended.connect(_on_call_ended)
	var interactor: Interactor = get_parent().get_node_or_null("Player/Head/Camera3D/Interactor") as Interactor
	if interactor != null:
		interactor.target_changed.connect(_on_target_changed)
	ShiftManager.time_changed.connect(_on_first_tick)
	ShiftManager.time_changed.connect(_on_story_time)
	DialogueManager.dialogue_finished.connect(_on_dialogue_finished)
	GuestManager.satisfaction_changed.connect(_on_satisfaction_changed)
	_rng.randomize()
	for room_id: int in day.dirty_rooms:
		RoomManager.set_needs_cleaning(room_id)
	_bind_preexisting_records()
	for r: RoomData in RoomManager.get_rooms():
		_last_status[r.id] = r.status
	RoomManager.room_status_changed.connect(_on_room_status_changed)
	RoomManager.reservations_changed.connect(_refresh_holds)
	var spawner: GuestSpawner = _spawner()
	if spawner != null:
		spawner.child_entered_tree.connect(_on_spawner_child)
	for room_id: int in day.closed_rooms:
		_close_room(room_id)
	_refresh_holds()
	if day.tool_chest_scene != null:
		var chest: Node3D = day.tool_chest_scene.instantiate() as Node3D
		get_parent().add_child(chest)
		chest.global_position = day.tool_chest_position
		chest.rotation_degrees.y = day.tool_chest_yaw_degrees
	for screen: Node in get_tree().get_nodes_in_group(&"computer_screen"):
		(screen as ComputerScreen).set_supplies_enabled(day.supplies_tab_enabled)
	for item_id: Variant in day.stock_overrides:
		InventoryManager.set_stock(StringName(item_id), int(day.stock_overrides[item_id]))
	if day.beats_scene != null:
		_beats = day.beats_scene.instantiate()
		add_child(_beats)


## Story guests already staying at the start of the day: their record (for a satisfaction lock).
func _bind_preexisting_records() -> void:
	for g: StoryGuestData in day.story_guests:
		if not g.preexisting:
			continue
		for rec: GuestRecord in GuestManager.get_guests():
			if rec.display_name == g.display_name and rec.state == GuestRecord.State.STAYING:
				_story_records[g.id] = rec
				rec.persistent = g.persistent
				if g.locked_satisfaction >= 0:
					rec.satisfaction = g.locked_satisfaction


## The desk note has nothing to interact with, so its hint comes when the shift clock starts.
func _on_first_tick(_minute: int) -> void:
	if not ShiftManager.running:
		return
	ShiftManager.time_changed.disconnect(_on_first_tick)
	_show_hint(&"note")


func _on_room_status_changed(room_id: int, status: int) -> void:
	var prev: int = _last_status.get(room_id, -1)
	_last_status[room_id] = status
	if prev == RoomData.Status.NEEDS_CLEANING and \
			(status == RoomData.Status.AVAILABLE or status == RoomData.Status.RESERVED):
		TaskManager.complete_task(&"clean_room")
	elif prev == RoomData.Status.OCCUPIED and status == RoomData.Status.NEEDS_CLEANING:
		TaskManager.complete_task(&"check_out_guest")
	_refresh_holds()


## Each scripted guest's room is held for them until they get a room. Guests listed first win
## a shared room; the next one holds it once the first has been given it.
func _refresh_holds() -> void:
	for g: StoryGuestData in day.story_guests:
		if g.held_room <= 0 or g.preexisting or _was_assigned(g):
			continue
		if RoomManager.get_holder(g.held_room) == "":
			RoomManager.hold_room(g.held_room, g.display_name)


func _was_assigned(g: StoryGuestData) -> bool:
	for res: ReservationData in RoomManager.get_reservations():
		if res.guest_name == g.display_name and (res.status == ReservationData.Status.CHECKED_IN \
				or res.status == ReservationData.Status.CHECKED_OUT):
			return true
	return false


## First time the player looks at a kind of object, show its one-line hint.
func _on_target_changed(target: Interactable) -> void:
	if target == null:
		return
	var kind: StringName = _hint_kind(target)
	if kind == &"" or _seen_hints.has(kind) or not day.hints.has(String(kind)):
		return
	_show_hint(kind)


func _show_hint(kind: StringName) -> void:
	if _seen_hints.has(kind) or not day.hints.has(String(kind)):
		return
	_seen_hints[kind] = true
	get_tree().call_group("hud", "show_message", String(day.hints[String(kind)]), 5.0)


func _find_door(node: Node) -> Door:
	while node != null and not node is Door:
		node = node.get_parent()
	return node as Door


func _hint_kind(target: Interactable) -> StringName:
	var owner_node: Node = target.get_parent()
	if owner_node is ManagerNote:
		return &"note"
	var door: Door = _find_door(owner_node)
	if door != null:
		return &"door" if door.room_id == -1 else &""
	if owner_node is Telephone:
		return &"phone"
	if owner_node is GuestRegister:
		return &"register"
	if owner_node.get_parent() is KeyRack:
		return &"key_rack"
	if owner_node is Computer:
		return &"computer"
	if owner_node is CleaningPoint:
		return &"cleaning"
	if owner_node is SupplyPoint:
		match (owner_node as SupplyPoint).item_id:
			&"fuel":
				return &"fuel"
			&"cleaning", &"soap", &"towels":
				return &"supplies"
			&"pillows", &"coffee", &"ice", &"bulbs":
				return (owner_node as SupplyPoint).item_id
		return &""
	if owner_node is RoomServicePoint:
		return &"tray"
	if owner_node is GeneratorPoint:
		return &"generator"
	if owner_node is ToolChest:
		return &"chest"
	return &""


func _spawner() -> GuestSpawner:
	return get_parent().get_node_or_null("Simulator/GuestSpawner") as GuestSpawner


func _arrival_of(g: StoryGuestData) -> int:
	return _arrival_override.get(g.id, g.arrival_minute)


## The day's timeline: scripted guests walk in, scripted check-outs, and idle gaps get filled.
func _on_story_time(minute: int) -> void:
	if not ShiftManager.running:
		return
	if day.guests_wait_for_event != &"" and not EventManager.has_flag(FLAG_GUESTS_OPEN):
		return
	var spawner: GuestSpawner = _spawner()
	if spawner == null:
		return
	for g: StoryGuestData in day.story_guests:
		if g.preexisting:
			_try_preexisting_checkout(spawner, g, minute)
		elif not _story_guests.has(g.id):
			if minute >= _arrival_of(g) and _can_arrive(g):
				_spawn_story_guest(spawner, g)
		elif g.stay_minutes > 0 and not _checkout_started.has(g.id):
			var rec: GuestRecord = _story_records.get(g.id)
			if rec != null and rec.state == GuestRecord.State.STAYING \
					and minute >= rec.checkin_minute + g.stay_minutes:
				_start_checkout(spawner, g, rec)
	_tick_requests(minute)
	_tick_idle(minute)


## The next scripted service request phones in once its minute has come. If no guest can ask
## yet (nobody staying, phone queue busy) it waits and tries again next minute.
func _tick_requests(minute: int) -> void:
	if _next_request >= day.request_minutes.size() or _next_request >= day.request_types.size():
		return
	if minute < day.request_minutes[_next_request]:
		return
	var dispatcher: PhoneDispatcher = get_tree().get_first_node_in_group(&"phone_dispatcher") as PhoneDispatcher
	if dispatcher == null or dispatcher.queue_size() > 0:
		return
	var type: StringName = StringName(day.request_types[_next_request])
	if not dispatcher.is_feasible(&"service", type):
		return
	dispatcher.queue_call(&"service", type)
	_next_request += 1


## A guest who books by phone only comes once the booking exists (and was not cancelled).
func _can_arrive(g: StoryGuestData) -> bool:
	if g.booking_event == &"":
		return true
	if not _bookings.has(g.id):
		return false
	var res: ReservationData = RoomManager.get_reservation(_bookings[g.id])
	return res != null and res.status == ReservationData.Status.PENDING


func _spawn_story_guest(spawner: GuestSpawner, g: StoryGuestData) -> void:
	var guest: Guest = spawner.spawn_story_guest(g, _bookings.get(g.id, ""))
	if guest == null:
		return  # no free desk slot: try again next minute
	_story_guests[g.id] = guest
	_story_records[g.id] = guest.record
	guest.checked_in.connect(_on_story_checked_in.bind(g))
	if g.has_companion:
		var companion: Follower = Follower.create(guest, g.companion_tint)
		get_parent().add_child(companion)


## A guest who was already staying at the start of the day comes down to check out.
func _try_preexisting_checkout(spawner: GuestSpawner, g: StoryGuestData, minute: int) -> void:
	if _checkout_started.has(g.id) or minute < _arrival_of(g):
		return
	var rec: GuestRecord = null
	for r: GuestRecord in GuestManager.get_guests():
		if r.display_name == g.display_name and r.state == GuestRecord.State.STAYING:
			rec = r
	if rec == null:
		_checkout_started[g.id] = true
		return
	_story_records[g.id] = rec
	_start_checkout(spawner, g, rec)


func _start_checkout(spawner: GuestSpawner, g: StoryGuestData, rec: GuestRecord) -> void:
	var guest: Guest = spawner.spawn_checkout(rec, g)
	if guest == null:
		return  # desk full: next minute
	_checkout_started[g.id] = true
	_story_guests[g.id] = guest
	if g.dialogue_checkout != null:
		guest.dialogue_checkout = g.dialogue_checkout


# --- Idle filler ------------------------------------------------------------------------------

func _tick_idle(minute: int) -> void:
	var step: int = 1 if _last_minute < 0 else clampi(minute - _last_minute, 0, 5)
	_last_minute = minute
	if day.idle_trigger_minutes <= 0:
		return
	if _is_busy():
		_idle_minutes = 0
		return
	_idle_minutes += step
	if _idle_minutes < day.idle_trigger_minutes:
		return
	_idle_minutes = 0
	if _pull_next_arrival(minute) or _spawn_random_walk_in():
		return
	var dispatcher: PhoneDispatcher = get_tree().get_first_node_in_group(&"phone_dispatcher") as PhoneDispatcher
	if dispatcher != null:
		dispatcher.queue_call(&"enquiry")


## Something for the player to do or watch: a guest on the move, the phone, open work, a dirty room.
func _is_busy() -> bool:
	var spawner: GuestSpawner = _spawner()
	if spawner != null and spawner.get_active_count() > 0:
		return true
	if DialogueManager.is_active():
		return true
	var phone: Telephone = get_tree().get_first_node_in_group(&"telephone") as Telephone
	if phone != null and phone.state != Telephone.State.IDLE:
		return true
	var dispatcher: PhoneDispatcher = get_tree().get_first_node_in_group(&"phone_dispatcher") as PhoneDispatcher
	if dispatcher != null and dispatcher.queue_size() > 0:
		return true
	for t: TaskData in TaskManager.get_tasks():
		if t.category in [&"guest", &"maintenance", &"closing"] and TaskManager.is_open(t.id):
			return true
	for r: RoomData in RoomManager.get_rooms():
		if r.status == RoomData.Status.NEEDS_CLEANING:
			return true
	return false


## The next scripted guest due within the pull window walks in now instead.
func _pull_next_arrival(minute: int) -> bool:
	var best: StoryGuestData = null
	for g: StoryGuestData in day.story_guests:
		var pending: bool = not _checkout_started.has(g.id) if g.preexisting \
				else not _story_guests.has(g.id) and _can_arrive(g)
		var t: int = _arrival_of(g)
		if not pending or t <= minute or t - minute > day.idle_pull_window:
			continue
		if best == null or t < _arrival_of(best):
			best = g
	if best == null:
		return false
	_arrival_override[best.id] = minute
	return true


func _spawn_random_walk_in() -> bool:
	var spawner: GuestSpawner = _spawner()
	if spawner == null:
		return false
	for r: RoomData in RoomManager.get_rooms():
		if r.status == RoomData.Status.AVAILABLE:
			return spawner.spawn_arrival(true) != null
	return false


# --- Small talk for random guests --------------------------------------------------------------

func _on_spawner_child(node: Node) -> void:
	var guest: Guest = node as Guest
	if guest == null or not guest.can_turn_away or guest.record == null or guest.record.persistent:
		return
	if guest.mode == Guest.Mode.CHECK_IN:
		var exchange: DialogueData = _take_banter()
		if exchange != null:
			guest.dialogue_ask = _with_inserted(guest.dialogue_ask, exchange.lines, guest.record.display_name)
	elif not day.farewell_lines.is_empty():
		var line: DialogueLine = DialogueLine.new()
		line.speaker = "{guest}"
		line.text = day.farewell_lines[_rng.randi() % day.farewell_lines.size()]
		guest.dialogue_checkout = _with_inserted(guest.dialogue_checkout, [line], guest.record.display_name)


func _take_banter() -> DialogueData:
	var free: Array[int] = []
	for i: int in day.banter.size():
		if not _used_banter.has(i):
			free.append(i)
	if free.is_empty():
		return null
	var pick: int = free[_rng.randi() % free.size()]
	_used_banter[pick] = true
	return day.banter[pick]


## Copy of `data` (same id) with `extra` lines inserted before its last line.
func _with_inserted(data: DialogueData, extra: Array, guest_name: String) -> DialogueData:
	var out: DialogueData = DialogueData.new()
	out.id = data.id
	out.choices = data.choices
	out.loop_sfx = data.loop_sfx
	var lines: Array[DialogueLine] = data.lines.duplicate()
	var at: int = maxi(lines.size() - 1, 0)
	for l: DialogueLine in extra:
		var copy: DialogueLine = l.duplicate() as DialogueLine
		copy.speaker = l.speaker.replace("{guest}", guest_name)
		lines.insert(at, copy)
		at += 1
	out.lines = lines
	return out


func _on_story_checked_in(reservation_id: String, g: StoryGuestData) -> void:
	if g.tip <= 0:
		return
	var res: ReservationData = RoomManager.get_reservation(reservation_id)
	if EconomyManager.record_income(g.tip, &"tip", "%s tip" % g.display_name,
			"tip:%s" % g.id, res.room_id if res != null else 0):
		get_tree().call_group("hud", "show_message", "%s left a $%d tip." % [g.display_name, g.tip])


## A choice in a story guest's opening dialogue: flag, satisfaction, then their reply.
func _on_dialogue_finished(id: StringName, choice: int) -> void:
	if choice < 0:
		return
	for g: StoryGuestData in day.story_guests:
		if g.dialogue_ask == null or g.dialogue_ask.id != id:
			continue
		if choice < g.choice_flags.size() and g.choice_flags[choice] != "":
			EventManager.set_flag(StringName(g.choice_flags[choice]))
		if choice < g.choice_satisfaction.size():
			GuestManager.adjust_satisfaction(_story_records.get(g.id), g.choice_satisfaction[choice])
		var guest: Guest = _live_guest(g.id)
		if guest != null and choice < g.choice_replies.size():
			DialogueManager.start.call_deferred(g.choice_replies[choice], guest)


## The story guest's node, or null if they have not arrived or have already left.
func _live_guest(id: StringName) -> Guest:
	var node: Variant = _story_guests.get(id)
	return node as Guest if is_instance_valid(node) else null


## Guests with a locked satisfaction snap back to it.
func _on_satisfaction_changed(guest_id: int, value: int) -> void:
	for g: StoryGuestData in day.story_guests:
		if g.locked_satisfaction < 0:
			continue
		var rec: GuestRecord = _story_records.get(g.id)
		if rec != null and rec.id == guest_id and value != g.locked_satisfaction:
			rec.satisfaction = g.locked_satisfaction


func _on_call_ended(call_id: StringName, _choice: int) -> void:
	for e: EventData in day.events.events if day.events != null else []:
		if e.phone_call == null or e.phone_call.id != call_id:
			continue
		if e.id == day.guests_wait_for_event:
			EventManager.set_flag(FLAG_GUESTS_OPEN)
		for g: StoryGuestData in day.story_guests:
			if g.booking_event == e.id and not _bookings.has(g.id):
				_book(g)


## A story guest's phone booking: a reservation for their arrival time.
func _book(g: StoryGuestData) -> void:
	var res: ReservationData = ReservationData.new()
	res.id = GuestManager.next_reservation_id()
	res.guest_name = g.display_name
	res.arrival_minute = g.arrival_minute
	res.requested_room_id = g.requested_room
	RoomManager.add_reservation(res)
	_bookings[g.id] = res.id
	get_tree().call_group("hud", "show_message", "Booked: %s, arriving around %s." % [
			g.display_name, ShiftManager.format_minute(g.arrival_minute)])


func _close_room(room_id: int) -> void:
	RoomManager.set_out_of_order(room_id)
	for node: Node in get_tree().get_nodes_in_group(&"room_doors"):
		var door: Door = node as Door
		if door != null and door.room_id == room_id:
			door.set_key_locked(true)
			door.add_child(PADLOCK_SCENE.instantiate())


## The closing beat has begun (chores done) and has not finished.
func is_closing_active() -> bool:
	return _closing_active


## True while the closing beat is waiting for the player (before the scare has started).
func is_closing_pending() -> bool:
	return _closing_active and not _closing_started


## Chores are done: dusk falls, a single thud sounds behind the closed room and the
## "Check noise" spot appears. The scare fires at the spot or at the gate, whichever comes first.
func begin_closing_beat() -> void:
	if _beats != null and _beats.has_method(&"begin_closing_beat"):
		_beats.call(&"begin_closing_beat")
		return
	if day == null or not day.closing_beat or _closing_active:
		return
	_closing_active = true
	var cycle: Node = get_tree().get_first_node_in_group(&"day_night_cycle")
	if cycle != null:
		cycle.process_mode = Node.PROCESS_MODE_DISABLED
	var lighting: DayNight = get_tree().get_first_node_in_group(&"day_night") as DayNight
	if lighting != null and day.lighting_preset != null:
		lighting.apply(day.lighting_preset)
	AudioManager.set_ambience(&"wind")
	for node: Node in get_tree().get_nodes_in_group(&"room_doors"):
		var door: Door = node as Door
		if door != null and door.room_id == day.closing_noise_room:
			_noise_door = door
	if _noise_door != null:
		AudioManager.play_sfx(&"board_thud")
		if day.noise_spot_scene != null:
			var spot_root: Node3D = day.noise_spot_scene.instantiate() as Node3D
			_noise_door.add_child(spot_root)
			_noise_spot = spot_root.get_node("Interactable") as Interactable
			_noise_spot.enabled = true
			_noise_spot.interacted.connect(func(_by: Node) -> void: play_closing())
	get_tree().call_group("hud", "show_message", "A thud, from the end of the wing.", 5.0)
	var check: TaskData = TaskData.new()
	check.id = CHECK_TASK_ID
	check.text = "Check Room %02d." % day.closing_noise_room
	check.category = &"story"
	check.priority = TaskData.Priority.URGENT
	TaskManager.add_task(check)
	_turn_toward_noise()


## A beat after the thud, Amy's camera swings toward the room it came from.
func _turn_toward_noise() -> void:
	await get_tree().create_timer(0.5).timeout
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player != null and _noise_door != null and not _closing_started:
		player.look_at_target(_noise_door.global_position + Vector3(0.0, 1.4, 0.0), 1.0)
		await get_tree().create_timer(1.2).timeout
		if day.noise_dialogue != null and not _closing_started and not DialogueManager.is_active():
			DialogueManager.start(day.noise_dialogue)


## The scare, then Gray goes to his room and Amy walks to the gate (finish_closing ends the day).
func play_closing() -> void:
	if not _closing_active or _closing_started:
		return
	_closing_started = true
	TaskManager.complete_task(CHECK_TASK_ID)
	if _noise_spot != null:
		_noise_spot.enabled = false
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	get_tree().call_group("player", "set_controls_enabled", false)
	var gray: Node3D = await _scare(player)
	get_tree().call_group("player", "set_controls_enabled", true)
	_send_gray_to_room(gray)
	_awaiting_gate = true
	scare_finished.emit()


## True once the scare is over and the day ends when Amy reaches the gate.
func is_awaiting_gate() -> bool:
	return _awaiting_gate


## Amy reached the gate after the scare: black-screen outro, then closing_finished.
func finish_closing() -> void:
	if not _awaiting_gate:
		return
	_awaiting_gate = false
	await play_outro()


## A story day with no scare closing beat ended at the gate (or a beats closing is done):
## outro captions, the day's complete flag, then closing_finished. Safe to call once.
func play_outro() -> void:
	if _outro_playing:
		return
	_outro_playing = true
	get_tree().call_group("player", "set_controls_enabled", false)
	if _beats != null and _beats.has_method(&"play_gate_beat"):
		await _beats.call(&"play_gate_beat")
	var fade: ScreenFade = get_tree().get_first_node_in_group(&"screen_fade") as ScreenFade
	for i: int in day.outro_captions.size():
		var sub: String = day.outro_sub_captions[i] if i < day.outro_sub_captions.size() else ""
		if fade != null:
			await fade.fade_out(1.0 if i == 0 else 0.4, day.outro_captions[i], sub)
		await get_tree().create_timer(2.6).timeout
	if not day.complete_flag.is_empty():
		EventManager.set_flag(day.complete_flag)
	closing_finished.emit()


## Gray walks straight from the scare spot to his room's door, stops, works the handle, opens it,
## steps in and shuts it. The door then stays locked for the rest of the day.
func _send_gray_to_room(gray: Node3D) -> void:
	if gray == null or not is_instance_valid(gray):
		return
	var door: Door = null
	for node: Node in get_tree().get_nodes_in_group(&"room_doors"):
		if (node as Door).room_id == day.scare_guest_room:
			door = node as Door
	if door == null:
		gray.queue_free()
		return
	var y: float = gray.global_position.y
	var front: Vector3 = Vector3(door.global_position.x, y, door.global_position.z)
	var out_dir: Vector3 = door.global_basis.z
	out_dir.y = 0.0
	out_dir = out_dir.normalized()
	# Approach square-on: a point out on the walkway, then up to the door.
	await _gray_walk(gray, front + out_dir * 1.4)
	await _gray_walk(gray, front + out_dir * 0.55)
	if not is_instance_valid(gray):
		return
	_gray_anim(gray, &"idle")
	var face: Vector3 = front - gray.global_position
	gray.global_rotation.y = atan2(-face.x, -face.z)
	await get_tree().create_timer(0.7).timeout  # key in the lock
	door.turn_handle(0.3)
	await get_tree().create_timer(0.6).timeout
	door.set_open(true, gray)
	await get_tree().create_timer(0.35).timeout
	await _gray_walk(gray, front - out_dir * 0.9)
	if is_instance_valid(gray):
		gray.queue_free()
	await get_tree().create_timer(0.3).timeout
	if is_instance_valid(door):
		door.set_key_locked(true)  # closes the door; the player cannot open it


## Walks Gray to a point along the navmesh at GRAY_WALK_SPEED, turning to face where he is going.
func _gray_walk(gray: Node3D, target: Vector3) -> void:
	_gray_anim(gray, &"walk")
	if not is_instance_valid(gray):
		return
	for point: Vector3 in NavRoute.leg(gray.get_world_3d(), gray.global_position, target):
		await _gray_step(gray, point)


## One straight stretch of a navmesh path.
func _gray_step(gray: Node3D, target: Vector3) -> void:
	while is_instance_valid(gray) and gray.global_position.distance_to(target) > 0.03:
		var delta: float = get_process_delta_time()
		var step: Vector3 = target - gray.global_position
		gray.global_rotation.y = lerp_angle(gray.global_rotation.y, atan2(-step.x, -step.z), clampf(10.0 * delta, 0.0, 1.0))
		gray.global_position = gray.global_position.move_toward(target, GRAY_WALK_SPEED * delta)
		await get_tree().process_frame


func _gray_anim(gray: Node3D, anim: StringName) -> void:
	var model: Node = gray.get_node_or_null("Model") if is_instance_valid(gray) else null
	if model != null and model.has_method(&"play"):
		model.call(&"play", anim, 0.2)


## A sting, Gray appears right behind the player and the camera turns to him; he speaks.
func _scare(player: Player) -> Node3D:
	AudioManager.play_sfx(&"scare_sting")
	var gray: Node3D = null
	if player != null and day.scare_guest_scene != null:
		gray = day.scare_guest_scene.instantiate() as Node3D
		get_parent().add_child(gray)
		var flat_back: Vector3 = player.global_basis.z
		flat_back.y = 0.0
		gray.global_position = player.global_position + flat_back.normalized() * day.scare_distance
		gray.look_at(Vector3(player.global_position.x, gray.global_position.y, player.global_position.z), Vector3.UP)
	if player != null and gray != null:
		player.look_at_target(gray.global_position + Vector3(0.0, 1.6, 0.0), 0.35)
	await get_tree().create_timer(0.8).timeout
	if day.scare_dialogue != null and gray != null:
		DialogueManager.start(day.scare_dialogue, gray)
		var choice: int = -1
		while true:
			var result: Array = await DialogueManager.dialogue_finished
			if result[0] == day.scare_dialogue.id:
				choice = result[1]
				break
		await get_tree().process_frame
		get_tree().call_group("player", "set_controls_enabled", false)
		if choice >= 0 and choice < day.scare_replies.size() and day.scare_replies[choice] != null:
			DialogueManager.start(day.scare_replies[choice], gray)
			while true:
				var reply_id: StringName = (await DialogueManager.dialogue_finished)[0]
				if reply_id == day.scare_replies[choice].id:
					break
			await get_tree().process_frame
	return gray
