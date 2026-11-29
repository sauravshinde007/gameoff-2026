extends Node3D

const TITLE_SCENE: String = "res://scenes/ui/title_screen.tscn"

## Day flow: spawn at the entrance gate -> "DAY n" caption -> walk to reception and unlock the
## front door -> start-time caption, shift starts -> shift ends -> lock the front door from outside
## -> walk out through the gate -> shift report.
@export var day_number: int = 1
@export var day_caption_format: String = "DAY %d"
@export var intro_message: String = "Walk up to the reception and unlock the front door to open the motel."
@export var intro_message_seconds: float = 7.0
## Shown under the start time while the screen is black.
@export var shift_start_subcaption: String = "Shift started"
@export var closing_message: String = "Shift's over. Close up, lock the doors, then head out through the gate."
@export var closing_message_seconds: float = 7.0
@export var service_door_path: NodePath = ^"Motel/Service/Doors/ServiceDoor"
## Inside doors of the reception building. Each one left open at shift end gets a "close" task.
@export var building_door_paths: Array[NodePath] = [^"Motel/Service/Doors/OfficeDoor",
		^"Motel/Service/Doors/LaundryDoor", ^"Motel/Service/Doors/StorageDoor"]
@export var lock_from_inside_message: String = "Step outside first, then lock the door."
@export var fade_out_seconds: float = 1.2
@export var caption_hold_seconds: float = 1.6
@export var fade_in_seconds: float = 1.5
@export var boot_fade_seconds: float = 1.0
@export var end_fade_seconds: float = 2.5

@onready var interactor: Interactor = $Player/Head/Camera3D/Interactor
@onready var hud: CanvasLayer = $HUD
@onready var day_night: DayNight = $DayNight
@onready var screen_fade: ScreenFade = $ScreenFade
@onready var end_screen: EndScreen = $EndScreen
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var gate_exit: Area3D = $GateExit
## Other ways into the reception/staff area. They stay locked until the front door is unlocked.
@onready var back_doors: Array[Door] = _find_back_doors()

var _entrance: Door
## Who turned the key: the door opens away from them once the shift-start caption is done.
var _unlocker: Node3D
var _report: Dictionary = {}
var _day_over: bool = false


func _ready() -> void:
	if SaveGame.current_day > 0:
		day_number = SaveGame.current_day  # a Continue: the director loaded this day
	interactor.focus_changed.connect(hud.set_prompt)
	EventManager.flag_set.connect(_on_flag_set)
	ShiftManager.shift_ended.connect(_on_shift_ended)
	end_screen.restart_requested.connect(restart)
	end_screen.next_day_requested.connect(start_next_day)
	pause_menu.restart_requested.connect(restart)
	pause_menu.title_requested.connect(quit_to_title)
	gate_exit.body_entered.connect(_on_gate_exit_entered)
	var director: StoryDirector = _story_director()
	if director != null:
		director.closing_finished.connect(_on_story_closing_finished)
		director.scare_finished.connect(_on_scare_finished)
	_entrance = get_tree().get_first_node_in_group(&"entrance_doors") as Door
	if _entrance != null:
		_entrance.key_requested.connect(_on_entrance_key)
		_entrance.set_key_locked(true)
		_entrance.set_key_action("Unlock")
	_set_back_doors_locked(true)
	_begin_day()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_K and OS.is_debug_build():
		_debug_skip_to_closing()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_fullscreen"):
		var fullscreen: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()


## Debug (K): open up and jump to the end of the shift, so the closing chores and the scare can
## be tested straight away. Pressed before the shift starts, it also starts the day.
func _debug_skip_to_closing() -> void:
	if _day_over or ShiftManager.get_minute() >= ShiftManager.data.end_minute:
		return
	if not EventManager.has_flag(&"shift_started"):
		_set_back_doors_locked(false)
		_open_entrance()
		TaskManager.activate()
		EventManager.set_flag(&"shift_started_debug")
	get_tree().call_group("player", "set_controls_enabled", true)
	ShiftManager.debug_end_now()


func _on_flag_set(flag: StringName) -> void:
	if flag == &"shift_started":
		_begin_night()


## Black screen with the "DAY n" caption (same fade as the shift-start time caption), then the
## player is standing at the entrance gate.
func _begin_day() -> void:
	get_tree().call_group("player", "set_controls_enabled", false)
	screen_fade.set_black()
	await screen_fade.fade_out(boot_fade_seconds, day_caption_format % day_number)
	await get_tree().create_timer(caption_hold_seconds).timeout
	await screen_fade.fade_in(fade_in_seconds)
	get_tree().call_group("player", "set_controls_enabled", true)
	get_tree().call_group("hud", "show_message", intro_message, intro_message_seconds)


## Front door key actions: "Unlock" opens the motel (starts the shift), "Lock" closes up after it.
func _on_entrance_key(action: String, by: Node) -> void:
	if action == "Unlock":
		# The door stays shut until the start-time caption has played (see _begin_night).
		_unlocker = by as Node3D
		_entrance.set_key_action("")
		AudioManager.play_sfx(&"door_handle", _entrance.global_position)
		_set_back_doors_locked(false)
		EventManager.set_flag(&"shift_started")
	elif action == "Lock":
		if _is_inside_reception(by as Node3D):
			get_tree().call_group("hud", "show_message", lock_from_inside_message)
			return
		_entrance.set_key_action("")
		_entrance.set_key_locked(true)
		AudioManager.play_sfx(&"door_handle", _entrance.global_position)
		TaskManager.complete_task(&"lock_up")


## Service door "Lock" at the end of the shift (from either side).
func _on_service_key(action: String, _by: Node, door: Door) -> void:
	if action != "Lock":
		return
	door.set_key_action("")
	door.set_key_locked(true)
	AudioManager.play_sfx(&"door_handle", door.global_position)
	TaskManager.complete_task(&"lock_service_door")


func _find_back_doors() -> Array[Door]:
	var found: Array[Door] = []
	var door: Door = get_node_or_null(service_door_path) as Door
	if door != null:
		found.append(door)
	return found


func _set_back_doors_locked(locked: bool) -> void:
	for d: Door in back_doors:
		d.set_key_locked(locked)


## The reception (the door's parent scene) is on the inside; compare sides along the door normal.
func _is_inside_reception(node: Node3D) -> bool:
	if node == null:
		return false
	var room: Node3D = _entrance.get_parent() as Node3D
	var normal: Vector3 = _entrance.global_basis.z
	var inside_sign: float = signf((room.global_position - _entrance.global_position).dot(normal))
	return signf((node.global_position - _entrance.global_position).dot(normal)) == inside_sign


## End of shift (10 PM): operating costs charged and the report built now (so the closing tasks
## don't count in it); then the player locks up and walks out through the gate.
func _on_shift_ended() -> void:
	var director: ShiftDirector = get_tree().get_first_node_in_group(&"shift_director") as ShiftDirector
	_report = director.finish_shift() if director != null else {}
	AudioManager.play_sfx(&"end_sting")
	for path: NodePath in building_door_paths:
		var door: Door = get_node_or_null(path) as Door
		if door == null or not door.is_open():
			continue
		var id: StringName = StringName("close_door_%s" % String(door.name).to_snake_case())
		_add_closing_task(id, "Close the %s door." % door.door_name)
		door.open_changed.connect(func(open: bool) -> void:
			if not open:
				TaskManager.complete_task(id))
	for door: Door in back_doors:
		_add_closing_task(&"lock_service_door", "Lock the service door.")
		door.set_key_action("Lock")
		door.key_requested.connect(_on_service_key.bind(door))
	if _entrance != null:
		_add_closing_task(&"lock_up", "Lock the front door from outside.")
		_entrance.set_key_action("Lock", func(n: Node) -> bool: return not _is_inside_reception(n as Node3D))
	_add_closing_task(&"leave_gate", "Leave through the entrance gate.")
	TaskManager.task_completed.connect(_on_closing_task_done)
	_on_closing_task_done(&"")
	get_tree().call_group("hud", "show_message", closing_message, closing_message_seconds)


## The gate opens once every closing chore (except walking out) is done.
func _on_closing_task_done(_id: StringName) -> void:
	for t: TaskData in TaskManager.get_tasks():
		if t.category == &"closing" and t.id != &"leave_gate" and not TaskManager.is_completed(t.id):
			return
	if TaskManager.task_completed.is_connected(_on_closing_task_done):
		TaskManager.task_completed.disconnect(_on_closing_task_done)
	gate_exit.monitoring = true
	if _entrance != null:
		get_tree().call_group("hud", "show_message", "All locked up. Leave through the gate.", closing_message_seconds)
	var director: StoryDirector = _story_director()
	if director != null:
		director.begin_closing_beat()


func _add_closing_task(id: StringName, text: String) -> void:
	var t: TaskData = TaskData.new()
	t.id = id
	t.text = text
	t.category = &"closing"
	t.mandatory = true
	t.high_priority = true
	TaskManager.add_task(t)


func _story_director() -> StoryDirector:
	return get_tree().get_first_node_in_group(&"story_director") as StoryDirector


func _on_gate_exit_entered(body: Node3D) -> void:
	if _day_over or not body.is_in_group(&"player"):
		return
	var director: StoryDirector = _story_director()
	if director != null and director.is_closing_active():
		# Story closing beat: the scare plays first, then closing_finished ends the day.
		if director.is_closing_pending():
			director.play_closing()
		elif director.is_awaiting_gate():
			director.finish_closing()
		return
	if director != null:
		# Story day with no scare at the close: outro, then closing_finished saves and ends it.
		director.play_outro()
		return
	_day_over = true
	TaskManager.complete_task(&"leave_gate")
	_end_day()


## The scare ended with Amy already standing in the gate: finish now.
func _on_scare_finished() -> void:
	var director: StoryDirector = _story_director()
	for body: Node3D in gate_exit.get_overlapping_bodies():
		if body.is_in_group(&"player") and director != null:
			director.finish_closing()


## The story closing beat is over (the screen is black): autosave, then Day complete screen.
func _on_story_closing_finished() -> void:
	if _day_over:
		return
	SaveGame.write_day_complete(day_number)
	_day_over = true
	TaskManager.complete_task(&"leave_gate")
	var director: StoryDirector = _story_director()
	if director != null and not director.day.end_title.is_empty():
		end_screen.set_day_complete(director.day.end_title, day_number + 1)
	_end_day()


## End screen "Start Day N": the autosave was just written, so load that day fresh at the gate.
func start_next_day(next_day: int) -> void:
	if not SaveGame.DAYS.has(next_day):
		return
	_reset_all()
	SaveGame.requested_day = next_day
	get_tree().reload_current_scene()


## Controls off, fade to black, then the shift report screen.
func _end_day() -> void:
	get_tree().call_group("player", "set_controls_enabled", false)
	await screen_fade.fade_out(end_fade_seconds)
	AudioManager.set_ambience(&"")
	end_screen.show_screen(_report)


## Fresh run: reset every global system, then reload the scene (back to the day intro).
func restart() -> void:
	_reset_all()
	if SaveGame.current_day > 0:
		SaveGame.requested_day = SaveGame.current_day  # restart a continued day from its save
	get_tree().reload_current_scene()


func quit_to_title() -> void:
	_reset_all()
	get_tree().change_scene_to_file(TITLE_SCENE)


func _reset_all() -> void:
	ShiftManager.reset()
	EventManager.reset()
	TaskManager.reset()
	RoomManager.reset()
	EconomyManager.reset()
	GuestManager.reset()
	InventoryManager.reset()
	DialogueManager.reset()
	AudioManager.stop_all()
	get_tree().paused = false


## The door unlocks and swings open once the caption is done.
func _open_entrance() -> void:
	if _entrance == null:
		return
	_entrance.set_key_locked(false)
	_entrance.turn_handle()
	_entrance.set_open(true, _unlocker)


## Fade to black with the start time -> fade in -> the clock starts. Lighting follows the clock
## through DayNightCycle (dawn at 6 AM, day, sunset, night by the 10 PM end).
func _begin_night() -> void:
	get_tree().call_group("player", "set_controls_enabled", false)
	await screen_fade.fade_out(fade_out_seconds, ShiftManager.get_time_text(), shift_start_subcaption)
	await get_tree().create_timer(caption_hold_seconds).timeout
	TaskManager.activate()
	await screen_fade.fade_in(fade_in_seconds)
	_open_entrance()
	get_tree().call_group("player", "set_controls_enabled", true)
	ShiftManager.start()
