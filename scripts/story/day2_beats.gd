class_name Day2Beats
extends Node
## Day 2 "Brushed off" one-off beats, on top of StoryDirector (StoryDayData.beats_scene).
## Arrival: overnight changes around the closed room (tape pressed flat, boot prints, fresh tape
## on the end-wall sheeting), each noticed once with a line and a flag. Also completes the day's
## story tasks the simulator does not know about (Room 03, supplies, first delivery).
## Generator: it stalls mid-morning; the tools in the chest are out of their slots and the wrench
## is missing (it lies in the rear yard). Repair, then every tool goes back.
## Closing: dusk at the end of the shift. In the staff corridor mirror Amy sees a man in the
## archway behind her (Gray, on the mirror-only layer); she turns and it is empty. At the gate her
## camera swings to Gray's truck, parked off the highway with its nose in the trees.

const SHEETING_SCENE: PackedScene = preload("res://scenes/props/story/room06_sheeting.tscn")
const WRENCH_SCENE: PackedScene = preload("res://scenes/props/story/wrench.tscn")
const CARD_SCENE: PackedScene = preload("res://scenes/props/story/card_prop.tscn")
const TRUCK_SCENE: PackedScene = preload("res://scenes/props/vehicles/ggbot/car08_grey.tscn")
const TOWEL_SCENE: PackedScene = preload("res://scenes/props/story/used_towel.tscn")
const CIGARETTE_SCENE: PackedScene = preload("res://scenes/props/story/cigarette_butt.tscn")
const FLYER_SCENE: PackedScene = preload("res://scenes/props/story/wanted_flyer.tscn")
const PATROL_SCENE: PackedScene = preload("res://scenes/props/vehicles/ggbot/car02_black.tscn")
const GUEST_SCENE: PackedScene = preload("res://scenes/npcs/guest.tscn")
const SHERIFF_MODEL: PackedScene = preload("res://scenes/npcs/sheriff_clark.tscn")
const GRAY_MODEL: PackedScene = preload("res://scenes/npcs/mr_gray.tscn")
const WALT_CALL: DialogueData = preload("res://data/dialogue/story/walt_day2.tres")
const SHERIFF_WARNING: DialogueData = preload("res://data/dialogue/story/sheriff_d2_warning.tres")
const SHERIFF_REPLIES: Array[DialogueData] = [
	preload("res://data/dialogue/story/sheriff_d2_reply_0.tres"),
	preload("res://data/dialogue/story/sheriff_d2_reply_1.tres"),
	preload("res://data/dialogue/story/sheriff_d2_reply_2.tres")]
const WRENCH_SLOT: int = 1

@export var closed_room: int = 6
## Room Walt's note asks Amy to clean.
@export var note_room: int = 3
@export_group("Arrival clues")
## Fresh tape on the sheeting over the closed room's end wall (world space).
@export var sheeting_position: Vector3 = Vector3(-7.52, 0.0, -23.2)
@export var sheeting_yaw_degrees: float = -90.0
## Boot prints, in walking order (world XZ; height comes from the ground below).
@export var boot_prints: PackedVector2Array = PackedVector2Array([
	Vector2(-5.6, -17.9), Vector2(-6.1, -18.05), Vector2(-6.6, -17.9), Vector2(-7.1, -18.05),
	Vector2(-7.75, -18.5), Vector2(-7.9, -19.3), Vector2(-7.75, -20.1), Vector2(-7.9, -20.9),
	Vector2(-7.75, -21.7)])
@export var clue_radius: float = 1.8
@export var tape_line: String = "The tape on 06 has been pressed flat again. Smoothed down, like someone ran a thumb along it."
@export var prints_line: String = "Muddy boot prints. Big ones. They go round the end of the wing."
@export var sheeting_line: String = "Fresh tape on the plastic over 06's wall. Walt never said anyone fixed it."
@export var message_seconds: float = 6.0
@export_group("Generator and chest")
## Shift minute the generator stalls (waits for any dialogue to end).
@export var stall_minute: int = 600
@export var stall_message: String = "The generator coughs and dies. Ice and coffee are off."
@export var chest_disturbed_line: String = "These aren't where I left them. Nothing's in its slot. And the wrench is gone."
@export var wrench_position: Vector3 = Vector3(7.4, 0.0, 6.4)
@export var wrench_line: String = "The chest's wrench, in the dirt by the pallets. What's it doing out here?"
@export var return_task_text: String = "Put every tool back in the chest and close it."
@export_group("Gray leaves")
@export var gray_name: String = "Mr. Gray"
## Gray's truck (placeholder car) in the empty parking bay, nose in.
@export var truck_position: Vector3 = Vector3(-10.4, 0.0, -11.5)
@export var truck_yaw_degrees: float = 180.0
## Once Gray (walking out) is past this X, he leaves the path and walks to the truck's door.
@export var gray_truck_x: float = -5.5
## Where Gray stands to get in (offset from truck_position).
@export var truck_door_offset: Vector3 = Vector3(1.3, 0.0, 0.8)
## The truck's drive out: back out of the bay, down the lot, through the gate, off down the road.
@export var truck_route: PackedVector3Array = PackedVector3Array([
	Vector3(-10.4, 0.0, -8.0), Vector3(-12.6, 0.0, -4.0), Vector3(-13.6, 0.0, 3.5),
	Vector3(-14.0, 0.0, 9.4), Vector3(-15.5, 0.0, 15.5), Vector3(-48.0, 0.0, 15.5)])
@export var truck_speed: float = 5.0
## The model's front faces local +Z (true for the parked cars, which sit at 180 degrees nose in).
@export var truck_front_is_plus_z: bool = true
## Gray's card on the counter, offset from the desk cash stash.
@export var card_offset: Vector3 = Vector3(0.55, 0.0, 0.05)
@export var card_line: String = "Gray's card. 'Pest control. Rats, roaches, wasps.' A phone number, no address."
@export_group("Room 03 evidence")
## Towel on the bed and cigarette on the nightstand, in the Bed / BedsideA nodes' local space.
@export var towel_offset: Vector3 = Vector3(0.15, 0.62, 0.45)
@export var cigarette_offset: Vector3 = Vector3(0.0, 0.58, 0.0)
@export var towel_line: String = "A used towel, still damp. Nobody was booked into 03."
@export var cigarette_line: String = "A cigarette butt, stubbed out on the nightstand. It still smells fresh."
@export var cleaned_line: String = "A damp towel on the bed. A cigarette butt by the lamp. Nobody was booked into 03."
@export var computer_line: String = "Room 03: AVAILABLE. No check-in, no booking last night. So who was in there?"
@export_group("Sheriff")
## Game minutes after Walt's call before the patrol car turns up.
@export var sheriff_delay_minutes: int = 30
## He comes by this minute even if Amy never called Walt.
@export var sheriff_fallback_minute: int = 960
@export var patrol_route_in: PackedVector3Array = PackedVector3Array([
	Vector3(-48.0, 0.0, 15.5), Vector3(-15.5, 0.0, 15.5), Vector3(-14.0, 0.0, 9.4),
	Vector3(-13.4, 0.0, 3.5), Vector3(-12.8, 0.0, -1.0)])
@export var patrol_route_out: PackedVector3Array = PackedVector3Array([
	Vector3(-13.4, 0.0, 3.5), Vector3(-14.0, 0.0, 9.4), Vector3(-12.5, 0.0, 15.5),
	Vector3(48.0, 0.0, 15.5)])
## Where Clark steps out (offset from the parked car).
@export var clark_car_offset: Vector3 = Vector3(1.6, 0.0, 0.0)
## Clark's walk from the car to the desk (he stands at the end of the counter, not in a guest slot).
@export var clark_route_in: PackedVector3Array = PackedVector3Array([
	Vector3(-6.0, 0.0, -5.0), Vector3(2.5, 0.0, -4.6), Vector3(2.5, 0.0, -0.3), Vector3(1.75, 0.0, -0.4)])
@export var clark_walk_speed: float = 2.2
## His card on the counter: X/Z from his desk spot, height from the desk cash stash.
@export var sheriff_card_offset: Vector3 = Vector3(-0.15, 0.0, -0.75)
@export var sheriff_card_line: String = "County Sheriff's Office. Sheriff Clark. A direct number, written in pen on the back."
## Flyer on the reception notice board (NoticeBoard node local space; its face is +X).
@export var flyer_offset: Vector3 = Vector3(0.05, -0.08, -0.08)
@export var flyer_line: String = "WANTED. Armed robbery, assault. The photo is old and grainy. Forties, average build. Could be anyone."
@export_group("Closing")
## Dusk look applied when the shift ends (as on day 1).
@export var dusk_preset: LightingPreset = preload("res://data/lighting/sunset.tres")
@export var dusk_ambience: StringName = &"wind"
## The mirror moment fires when the player's eye is this far in front of the corridor mirror
## (metres along its facing) and within half_width of its centre line, looking into the glass.
@export var mirror_min_distance: float = 1.0
@export var mirror_max_distance: float = 3.8
@export var mirror_half_width: float = 0.8
## Minimum dot between the view direction and the direction into the glass.
@export_range(0.0, 1.0) var mirror_facing_dot: float = 0.85
## The figure stands this far in front of the mirror (metres along its facing): the archway
## from reception, behind the player. He stands to one side of her so her reflection never hides him.
@export var figure_distance: float = 5.15
@export var figure_side_offset: float = 0.5
@export var figure_max_side: float = 0.65
## Seconds of figure before the sting, and after it, before Amy turns.
@export var figure_lead_seconds: float = 0.7
@export var figure_hold_seconds: float = 1.8
@export var corridor_flicker_seconds: float = 1.4
@export var mirror_line: String = "Tired. Just tired."
## Gray's truck after the shift: off the far side of the highway, nose into the trees.
@export var verge_truck_position: Vector3 = Vector3(-30.0, 0.0, 25.2)
@export var verge_truck_yaw_degrees: float = 8.0
## A dirt track from the road edge to the truck (centre, size), so it reads as a side road.
@export var side_track_position: Vector3 = Vector3(-30.2, -0.04, 24.6)
@export var side_track_size: Vector3 = Vector3(3.2, 0.06, 5.0)
@export var gate_look_seconds: float = 1.4
@export var gate_hold_seconds: float = 3.2
@export var gate_caption: String = "A truck, nose in the trees."

const FLAG_TAPE: StringName = &"d2_tape_seen"
const FLAG_PRINTS: StringName = &"d2_bootprint_seen"
const FLAG_SHEETING: StringName = &"d2_sheeting_seen"
const TASK_CLEAN_NOTE: StringName = &"clean_room_03"
const TASK_SUPPLIES: StringName = &"buy_supplies"
const TASK_SERVE: StringName = &"serve_guests"
const TASK_RETURN: StringName = &"return_tools"
const FLAG_CHEST: StringName = &"d2_chest_disturbed"
const FLAG_WRENCH_FOUND: StringName = &"d2_wrench_found"
const FLAG_WRENCH_BACK: StringName = &"d2_wrench_returned"
const FLAG_STALL: StringName = &"d2_generator_stalled"
const FLAG_GRAY_CARD: StringName = &"gray_card"
const FLAG_GRAY_LEFT: StringName = &"d2_gray_left"
const FLAG_ROOM03: StringName = &"d2_room03_used"
const FLAG_TOWEL: StringName = &"d2_towel_seen"
const FLAG_CIGARETTE: StringName = &"d2_cigarette_seen"
const FLAG_REPORTED: StringName = &"walt_d2_reported"
const FLAG_WARNED: StringName = &"sheriff_warned"
const FLAG_SHERIFF_CARD: StringName = &"sheriff_card"
const FLAG_FLYER: StringName = &"flyer_seen"
const TASK_CHECK_03: StringName = &"check_room03_computer"
const TASK_CALL_WALT: StringName = &"call_walt"
const TASK_SHERIFF: StringName = &"talk_sheriff"
const FLAG_MIRROR: StringName = &"d2_mirror_seen"
const FLAG_TRUCK_SEEN: StringName = &"d2_truck_glimpsed"

var _last_status: Dictionary[int, int] = {}
var _chest: ToolChest
var _generator: GeneratorPoint
var _truck: Node3D
var _gray_leaving: bool = false
var _evidence: Array[Node3D] = []
## Shift minute the sheriff is due (-1 = not yet; Walt has not been told).
var _sheriff_due: int = -1
var _sheriff_started: bool = false
var _patrol: Node3D
var _clark: Guest
var _mirror: Node3D
## True from the end of the shift until the mirror moment has played.
var _mirror_armed: bool = false


func _ready() -> void:
	for r: RoomData in RoomManager.get_rooms():
		_last_status[r.id] = r.status
	RoomManager.room_status_changed.connect(_on_room_status_changed)
	EconomyManager.transaction_recorded.connect(_on_transaction)
	GuestManager.request_state_changed.connect(_on_request_state)
	var player: Node = get_tree().get_first_node_in_group(&"player")
	var interactor: Interactor = player.get_node_or_null("Head/Camera3D/Interactor") as Interactor \
			if player != null else null
	if interactor != null:
		interactor.target_changed.connect(_on_target_changed)
	ShiftManager.time_changed.connect(_on_time_changed)
	GuestManager.guest_state_changed.connect(_on_guest_state_changed)
	ShiftManager.shift_ended.connect(_on_shift_ended)
	set_process(false)
	_dress_arrival.call_deferred()


# --- Arrival clues ----------------------------------------------------------------------------

func _dress_arrival() -> void:
	await get_tree().physics_frame
	_restick_tape()
	var sheeting: Node3D = SHEETING_SCENE.instantiate() as Node3D
	get_parent().get_parent().add_child(sheeting)
	sheeting.global_position = sheeting_position
	sheeting.rotation_degrees.y = sheeting_yaw_degrees
	sheeting.call(&"set_fresh_tape", true)
	_add_trigger(sheeting_position + sheeting.global_basis.z * 1.0, FLAG_SHEETING, sheeting_line)
	var prints: Node3D = Node3D.new()
	prints.name = "BootPrints"
	get_parent().get_parent().add_child(prints)
	for i: int in boot_prints.size():
		_add_print(prints, i)
	if boot_prints.size() > 0:
		var first: Vector2 = boot_prints[0]
		_add_trigger(Vector3(first.x, 0.0, first.y), FLAG_PRINTS, prints_line)
	_set_up_generator()
	_truck = TRUCK_SCENE.instantiate() as Node3D
	_truck.name = "GrayTruck"
	get_parent().get_parent().add_child(_truck)
	_truck.global_position = truck_position
	_truck.rotation_degrees.y = truck_yaw_degrees
	_place_evidence()
	for screen: Node in get_tree().get_nodes_in_group(&"computer_screen"):
		(screen as ComputerScreen).opened.connect(_on_computer_opened)
	var phone: Telephone = _phone()
	if phone != null:
		phone.call_ended.connect(_on_phone_call_ended)
	DialogueManager.dialogue_finished.connect(_on_dialogue_finished)


## The closed room's tape was smoothed back down: one more strip, cleaner and straighter.
func _restick_tape() -> void:
	var door: Door = _room_door(closed_room)
	if door == null:
		return
	var padlock: Node3D = door.get_node_or_null("RoomPadlock") as Node3D
	if padlock == null:
		return
	var strip: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(1.0, 0.065, 0.004)
	strip.mesh = mesh
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.84, 0.18)
	mat.roughness = 0.7
	strip.material_override = mat
	strip.name = "TapeSmoothed"
	padlock.add_child(strip)
	strip.position = Vector3(0.02, 0.33, 0.062)
	strip.rotation_degrees = Vector3(0.0, 0.0, 27.0)


func _add_print(parent: Node3D, index: int) -> void:
	var p: Vector2 = boot_prints[index]
	var ground: Vector3 = _ground_at(Vector3(p.x, 0.0, p.y))
	var print_mesh: MeshInstance3D = MeshInstance3D.new()
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(0.13, 0.3)
	print_mesh.mesh = quad
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.17, 0.12, 0.08, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	print_mesh.material_override = mat
	print_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(print_mesh)
	print_mesh.global_position = ground + Vector3(0.0, 0.012, 0.0)
	# Each print points at the next one (the last copies the one before).
	var other: Vector2 = boot_prints[index + 1] if index + 1 < boot_prints.size() else p + (p - boot_prints[maxi(index - 1, 0)])
	var dir: Vector2 = other - p
	if dir.length() > 0.001:
		print_mesh.rotation.y = atan2(dir.x, dir.y)


func _ground_at(pos: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_viewport().world_3d.direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			pos + Vector3(0.0, 2.0, 0.0), pos + Vector3(0.0, -2.0, 0.0))
	var hit: Dictionary = space.intersect_ray(query)
	return hit["position"] if not hit.is_empty() else pos


## Walking near a clue for the first time shows Amy's line and sets its flag.
func _add_trigger(pos: Vector3, flag: StringName, line: String) -> void:
	var area: Area3D = Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2  # the player body
	var shape: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = clue_radius
	shape.shape = sphere
	area.add_child(shape)
	get_parent().get_parent().add_child(area)
	area.global_position = _ground_at(pos) + Vector3(0.0, 1.0, 0.0)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body.is_in_group(&"player"):
			_notice(flag, line)
			area.queue_free())


## Looking at the closed room's door notices the smoothed tape.
func _on_target_changed(target: Interactable) -> void:
	if target == null or EventManager.has_flag(FLAG_TAPE):
		return
	var node: Node = target.get_parent()
	while node != null and not node is Door:
		node = node.get_parent()
	if node != null and (node as Door).room_id == closed_room:
		_notice(FLAG_TAPE, tape_line)


func _notice(flag: StringName, line: String) -> void:
	if EventManager.has_flag(flag):
		return
	EventManager.set_flag(flag)
	get_tree().call_group("hud", "show_message", line, message_seconds)


func _room_door(room_id: int) -> Door:
	for node: Node in get_tree().get_nodes_in_group(&"room_doors"):
		var door: Door = node as Door
		if door != null and door.room_id == room_id:
			return door
	return null


# --- Generator and tool chest ----------------------------------------------------------------

func _set_up_generator() -> void:
	_generator = get_tree().get_first_node_in_group(&"generator") as GeneratorPoint
	if _generator != null:
		_generator.repaired.connect(_on_generator_repaired)
	_chest = get_tree().get_first_node_in_group(&"tool_chest") as ToolChest
	if _chest == null:
		return
	_chest.set_disturbed(PackedInt32Array([WRENCH_SLOT]), chest_disturbed_line)
	_chest.opened.connect(func() -> void: EventManager.set_flag(FLAG_CHEST), CONNECT_ONE_SHOT)
	_chest.tool_restored.connect(func(slot: int) -> void:
		if slot == WRENCH_SLOT:
			EventManager.set_flag(FLAG_WRENCH_BACK))
	var wrench: Node3D = WRENCH_SCENE.instantiate() as Node3D
	get_parent().get_parent().add_child(wrench)
	wrench.global_position = _ground_at(wrench_position)
	var pick: Interactable = wrench.get_node("Interactable") as Interactable
	pick.interacted.connect(func(_by: Node) -> void:
		EventManager.set_flag(FLAG_WRENCH_FOUND)
		_chest.hand_back(WRENCH_SLOT)
		AudioManager.play_sfx(&"key_pickup", wrench.global_position)
		get_tree().call_group("hud", "show_message", wrench_line, message_seconds)
		wrench.queue_free())


func _on_time_changed(minute: int) -> void:
	_check_sheriff(minute)
	if EventManager.has_flag(FLAG_STALL) or minute < stall_minute or not ShiftManager.running:
		return
	if _generator == null or DialogueManager.is_active():
		return
	EventManager.set_flag(FLAG_STALL)
	_generator.stall(stall_message)


func _on_generator_repaired() -> void:
	if TaskManager.get_task(TASK_RETURN) != null:
		return
	var task: TaskData = TaskData.new()
	task.id = TASK_RETURN
	task.text = return_task_text
	task.category = &"maintenance"
	task.mandatory = true
	TaskManager.add_task(task)


# --- Gray checks out ---------------------------------------------------------------------------

## Gray has checked out: his card is left on the counter, and he walks out to his truck.
func _on_guest_state_changed(guest_id: int, state: int) -> void:
	if state != GuestRecord.State.GONE or _gray_leaving:
		return
	var rec: GuestRecord = GuestManager.get_guest(guest_id)
	if rec == null or rec.display_name != gray_name:
		return
	_gray_leaving = true
	EventManager.set_flag(FLAG_GRAY_LEFT)
	_leave_card()
	_watch_gray_walk_out(rec)


func _leave_card() -> void:
	var stash: Node3D = get_tree().get_first_node_in_group(&"cash_stash") as Node3D
	if stash == null:
		return
	var card: Node3D = CARD_SCENE.instantiate() as Node3D
	get_parent().get_parent().add_child(card)
	card.global_position = stash.global_position + card_offset
	card.rotation_degrees.y = 12.0
	var pick: Interactable = card.get_node("Interactable") as Interactable
	pick.prompt_text = "Take Gray's card"
	pick.interacted.connect(func(_by: Node) -> void:
		EventManager.set_flag(FLAG_GRAY_CARD)
		AudioManager.play_sfx(&"key_pickup", card.global_position)
		get_tree().call_group("hud", "show_message", card_line, message_seconds)
		card.queue_free())


## Follow Gray's walk out; past the reception he turns off to his truck, gets in, and it drives off.
func _watch_gray_walk_out(rec: GuestRecord) -> void:
	var gray: Guest = null
	var spawner: GuestSpawner = get_tree().get_first_node_in_group(&"guest_spawner") as GuestSpawner
	if spawner != null:
		for child: Node in spawner.get_children():
			if child is Guest and (child as Guest).record == rec:
				gray = child as Guest
	while is_instance_valid(gray) and gray.global_position.x > gray_truck_x:
		await get_tree().process_frame
	if not is_instance_valid(gray):
		_drive_truck_away()
		return
	var door_side: Vector3 = truck_position + truck_door_offset
	gray._walk(PackedVector3Array([door_side]), [] as Array[Node3D], func() -> void:
		gray.visible = false  # in the cab
		gray._depart()
		_drive_after_delay())


func _drive_after_delay() -> void:
	await get_tree().create_timer(1.5).timeout
	_drive_truck_away()


func _drive_truck_away() -> void:
	if _truck != null:
		_drive(_truck, truck_route, func() -> void: _truck.visible = false)


## Drives a (placeholder) vehicle along `route`, turning to face each leg, then calls on_done.
func _drive(vehicle: Node3D, route: PackedVector3Array, on_done: Callable = Callable()) -> void:
	var tween: Tween = create_tween()
	var from: Vector3 = vehicle.global_position
	for point: Vector3 in route:
		var target: Vector3 = point
		tween.tween_callback(_face_vehicle.bind(vehicle, target))
		tween.tween_property(vehicle, "global_position", target, maxf(from.distance_to(target), 0.01) / truck_speed)
		from = target
	if on_done.is_valid():
		tween.tween_callback(on_done)


func _face_vehicle(vehicle: Node3D, target: Vector3) -> void:
	var dir: Vector3 = target - vehicle.global_position
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	var yaw: float = atan2(dir.x, dir.z) if truck_front_is_plus_z else atan2(-dir.x, -dir.z)
	create_tween().tween_property(vehicle, "global_rotation:y",
			lerp_angle(vehicle.global_rotation.y, yaw, 1.0), 0.4)


## Gray's truck (story beats on later days put it somewhere else).
func get_truck() -> Node3D:
	return _truck


# --- Room 03 evidence and the call to Walt ------------------------------------------------------

## Someone used vacant Room 03 overnight: a damp towel on the bed, a cigarette on the nightstand.
func _place_evidence() -> void:
	var door: Door = _room_door(note_room)
	if door == null:
		return
	var room: Node = door.get_parent()
	var bed: Node3D = room.find_child("Bed", true, false) as Node3D
	var bedside: Node3D = room.find_child("BedsideA", true, false) as Node3D
	if bed != null:
		_spawn_evidence(TOWEL_SCENE, bed.global_transform * towel_offset, FLAG_TOWEL, towel_line)
	if bedside != null:
		_spawn_evidence(CIGARETTE_SCENE, _surface_at(bedside.global_transform * cigarette_offset),
				FLAG_CIGARETTE, cigarette_line)


func _spawn_evidence(scene: PackedScene, pos: Vector3, flag: StringName, line: String) -> void:
	var prop: Node3D = scene.instantiate() as Node3D
	get_parent().get_parent().add_child(prop)
	prop.global_position = pos
	prop.rotation_degrees.y = 20.0
	_evidence.append(prop)
	var look: Interactable = prop.get_node("Interactable") as Interactable
	look.interacted.connect(func(_by: Node) -> void:
		look.enabled = false
		_notice(flag, line)
		_evidence_found())


## A furniture top below `pos` if there is collision there, else `pos`.
func _surface_at(pos: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_viewport().world_3d.direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			pos + Vector3(0.0, 0.4, 0.0), pos + Vector3(0.0, -0.4, 0.0))
	query.collision_mask = 1
	var hit: Dictionary = space.intersect_ray(query)
	return hit["position"] if not hit.is_empty() else pos


func _evidence_found() -> void:
	if EventManager.has_flag(FLAG_ROOM03):
		return
	EventManager.set_flag(FLAG_ROOM03)
	_add_task(TASK_CHECK_03, "Check Room 03 on the computer.")


## Cleaning 03 before looking still turns the evidence up; the props go with the cleaning.
func _on_room03_cleaned() -> void:
	if not EventManager.has_flag(FLAG_ROOM03):
		get_tree().call_group("hud", "show_message", cleaned_line, message_seconds)
		EventManager.set_flag(FLAG_TOWEL)
		EventManager.set_flag(FLAG_CIGARETTE)
		_evidence_found()
	for prop: Node3D in _evidence:
		if is_instance_valid(prop):
			prop.queue_free()
	_evidence.clear()


func _on_computer_opened() -> void:
	if not EventManager.has_flag(FLAG_ROOM03) or not TaskManager.is_open(TASK_CHECK_03):
		return
	TaskManager.complete_task(TASK_CHECK_03)
	get_tree().call_group("hud", "show_message", computer_line, message_seconds)
	_add_task(TASK_CALL_WALT, "Call Walt about Room 03.")
	var phone: Telephone = _phone()
	if phone != null:
		phone.set_outgoing_call(WALT_CALL, "Call Walt", "WALT")


func _on_phone_call_ended(call_id: StringName, _choice: int) -> void:
	if call_id != WALT_CALL.id or EventManager.has_flag(FLAG_REPORTED):
		return
	EventManager.set_flag(FLAG_REPORTED)
	TaskManager.complete_task(TASK_CALL_WALT)
	_sheriff_due = ShiftManager.get_minute() + sheriff_delay_minutes


func _phone() -> Telephone:
	return get_tree().get_first_node_in_group(&"telephone") as Telephone


func _add_task(id: StringName, text: String, urgent: bool = false) -> void:
	if TaskManager.get_task(id) != null:
		return
	var task: TaskData = TaskData.new()
	task.id = id
	task.text = text
	task.category = &"story"
	task.mandatory = true
	if urgent:
		task.priority = TaskData.Priority.URGENT
	TaskManager.add_task(task)


# --- Sheriff Clark's warning --------------------------------------------------------------------

func _check_sheriff(minute: int) -> void:
	if _sheriff_started or not ShiftManager.running or DialogueManager.is_active():
		return
	var due: bool = (_sheriff_due >= 0 and minute >= _sheriff_due) or minute >= sheriff_fallback_minute
	if not due:
		return
	_sheriff_started = true
	_patrol = PATROL_SCENE.instantiate() as Node3D
	_patrol.name = "PatrolCar"
	get_parent().get_parent().add_child(_patrol)
	_patrol.global_position = patrol_route_in[0]
	var rest: PackedVector3Array = patrol_route_in.slice(1)
	_drive(_patrol, rest, _on_patrol_parked)


func _on_patrol_parked() -> void:
	get_tree().call_group("hud", "show_message", "A patrol car pulls into the lot.", message_seconds)
	_clark = _make_puppet(SHERIFF_MODEL)
	get_parent().get_parent().add_child(_clark)
	_clark.global_position = _patrol.global_position + clark_car_offset
	_clark.walk_speed = clark_walk_speed
	_clark._walk(clark_route_in, _entrance_doors(), _on_clark_at_desk)


## A walking body with Guest's movement and door handling, but no record, room or desk slot.
func _make_puppet(model_scene: PackedScene) -> Guest:
	var puppet: Guest = GUEST_SCENE.instantiate() as Guest
	puppet._done = true  # Guest's own desk logic stays out of it
	var spawner: GuestSpawner = get_tree().get_first_node_in_group(&"guest_spawner") as GuestSpawner
	if spawner != null:
		var look: StoryGuestData = StoryGuestData.new()
		look.model_scene = model_scene
		spawner._apply_look(puppet, look)
	return puppet


func _entrance_doors() -> Array[Node3D]:
	var spawner: GuestSpawner = get_tree().get_first_node_in_group(&"guest_spawner") as GuestSpawner
	return spawner.doors_for_exit() if spawner != null else [] as Array[Node3D]


func _on_clark_at_desk() -> void:
	_clark.face_toward(_clark.global_position + _clark.counter_direction)
	if _clark.model != null:
		_clark.model.play(&"idle")
	_clark.body_shape.set_deferred("disabled", false)
	_clark.interactable.prompt_text = "Talk to Sheriff Clark"
	_clark.interactable.enabled = true
	_clark.interactable.interacted.connect(_on_clark_talk)
	_add_task(TASK_SHERIFF, "Talk to the sheriff at the desk.", true)


func _on_clark_talk(by: Node) -> void:
	if DialogueManager.is_active() or EventManager.has_flag(FLAG_WARNED):
		return
	_clark.interactable.enabled = false
	NpcFacing.face(_clark, by as Node3D)
	DialogueManager.start(SHERIFF_WARNING, _clark)


func _on_dialogue_finished(id: StringName, choice: int) -> void:
	if id == SHERIFF_WARNING.id:
		var reply: DialogueData = SHERIFF_REPLIES[clampi(choice, 0, SHERIFF_REPLIES.size() - 1)]
		DialogueManager.start.call_deferred(reply, _clark)
		return
	for reply: DialogueData in SHERIFF_REPLIES:
		if id == reply.id:
			_sheriff_leaves()
			return


## The warning is done: card on the counter, flyer on the board, and he drives off.
func _sheriff_leaves() -> void:
	EventManager.set_flag(FLAG_WARNED)
	TaskManager.complete_task(TASK_SHERIFF)
	_leave_sheriff_card()
	_pin_flyer()
	var out: PackedVector3Array = PackedVector3Array()
	for i: int in range(clark_route_in.size() - 2, -1, -1):
		out.append(clark_route_in[i])
	out.append(_patrol.global_position + clark_car_offset)
	_clark._walk(out, _entrance_doors(), func() -> void:
		_clark.queue_free()
		_drive(_patrol, patrol_route_out, func() -> void: _patrol.visible = false))


func _leave_sheriff_card() -> void:
	var stash: Node3D = get_tree().get_first_node_in_group(&"cash_stash") as Node3D
	var spot: Vector3 = clark_route_in[clark_route_in.size() - 1]
	var card: Node3D = CARD_SCENE.instantiate() as Node3D
	get_parent().get_parent().add_child(card)
	var y: float = stash.global_position.y if stash != null else 1.05
	card.global_position = Vector3(spot.x + sheriff_card_offset.x, y, spot.z + sheriff_card_offset.z)
	card.rotation_degrees.y = -8.0
	var pick: Interactable = card.get_node("Interactable") as Interactable
	pick.prompt_text = "Take the sheriff's card"
	pick.interacted.connect(func(_by: Node) -> void:
		EventManager.set_flag(FLAG_SHERIFF_CARD)
		AudioManager.play_sfx(&"key_pickup", card.global_position)
		get_tree().call_group("hud", "show_message", sheriff_card_line, message_seconds)
		card.queue_free())


func _pin_flyer() -> void:
	var board: Node3D = get_tree().root.find_child("NoticeBoard", true, false) as Node3D
	if board == null:
		return
	var flyer: Node3D = FLYER_SCENE.instantiate() as Node3D
	board.add_child(flyer)
	flyer.position = flyer_offset
	flyer.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	get_tree().call_group("hud", "show_message", "Clark pins a flyer to the notice board on his way out.", message_seconds)
	var look: Interactable = flyer.get_node("Interactable") as Interactable
	look.interacted.connect(func(_by: Node) -> void:
		EventManager.set_flag(FLAG_FLYER)
		get_tree().call_group("hud", "show_message", flyer_line, message_seconds))


# --- Story tasks ------------------------------------------------------------------------------

func _on_room_status_changed(room_id: int, status: int) -> void:
	var prev: int = _last_status.get(room_id, -1)
	_last_status[room_id] = status
	if room_id == note_room and prev == RoomData.Status.NEEDS_CLEANING \
			and (status == RoomData.Status.AVAILABLE or status == RoomData.Status.RESERVED):
		TaskManager.complete_task(TASK_CLEAN_NOTE)
		_on_room03_cleaned()


func _on_transaction(tx: TransactionData) -> void:
	if tx.category == &"supplies":
		TaskManager.complete_task(TASK_SUPPLIES)


func _on_request_state(_request_id: String, state: int) -> void:
	if state == ServiceRequest.State.COMPLETED:
		TaskManager.complete_task(TASK_SERVE)


# --- Closing: dusk, the corridor mirror, the truck on the verge ------------------------------------

func _on_shift_ended() -> void:
	var cycle: Node = get_tree().get_first_node_in_group(&"day_night_cycle")
	if cycle != null:
		cycle.process_mode = Node.PROCESS_MODE_DISABLED
	var lighting: DayNight = get_tree().get_first_node_in_group(&"day_night") as DayNight
	if lighting != null and dusk_preset != null:
		lighting.apply(dusk_preset)
	AudioManager.set_ambience(dusk_ambience)
	_park_truck_on_verge()
	var corridor: Node = get_tree().root.find_child("StaffCorridor", true, false)
	_mirror = corridor.get_node_or_null("CorridorMirror") as Node3D if corridor != null else null
	if _mirror != null and not EventManager.has_flag(FLAG_MIRROR):
		_mirror_armed = true
		set_process(true)


## He "checked out" this morning, but the truck only went as far as a side road.
func _park_truck_on_verge() -> void:
	if _truck == null:
		return
	_truck.visible = true
	_truck.global_position = verge_truck_position
	_truck.rotation_degrees.y = verge_truck_yaw_degrees
	var track: CSGBox3D = CSGBox3D.new()
	track.name = "SideTrack"
	track.size = side_track_size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.33, 0.26, 0.18)
	mat.roughness = 1.0
	track.material = mat
	get_parent().get_parent().add_child(track)
	track.global_position = side_track_position
	track.rotation_degrees.y = verge_truck_yaw_degrees


func _process(_delta: float) -> void:
	if not _mirror_armed or not is_instance_valid(_mirror):
		set_process(false)
		return
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	var cam: Camera3D = get_viewport().get_camera_3d()
	if player == null or cam == null or not player.is_controls_enabled() or DialogueManager.is_active():
		return
	var xf: Transform3D = _mirror.global_transform.orthonormalized()
	var local: Vector3 = xf.affine_inverse() * cam.global_position
	if local.z < mirror_min_distance or local.z > mirror_max_distance or absf(local.x) > mirror_half_width:
		return
	if (-cam.global_basis.z).dot(-xf.basis.z) < mirror_facing_dot:
		return
	_mirror_armed = false
	set_process(false)
	_play_mirror_moment(player, xf, local.x)


## A man in the archway behind her, seen only in the glass; the sting, the light, she turns: nobody.
func _play_mirror_moment(player: Player, xf: Transform3D, eye_side: float) -> void:
	EventManager.set_flag(FLAG_MIRROR)
	var side: float = -signf(eye_side) if absf(eye_side) > 0.05 else 1.0
	var lateral: float = clampf(eye_side + side * figure_side_offset, -figure_max_side, figure_max_side)
	var spot: Vector3 = xf * Vector3(lateral, 0.0, figure_distance)
	spot.y = _ground_at(spot).y
	var figure: Node3D = GRAY_MODEL.instantiate() as Node3D
	figure.name = "MirrorFigure"
	get_parent().get_parent().add_child(figure)
	figure.global_position = spot
	figure.look_at(Vector3(player.global_position.x, spot.y, player.global_position.z), Vector3.UP)
	_mirror_only(figure)
	var model: Node = figure.get_node_or_null("Model")
	if model != null and model.has_method(&"play"):
		model.call(&"play", &"idle", 0.0)
	await get_tree().create_timer(figure_lead_seconds).timeout
	AudioManager.play_sfx(&"scare_sting")
	get_tree().call_group(&"staff_corridor_lights", "flicker", corridor_flicker_seconds)
	await get_tree().create_timer(figure_hold_seconds).timeout
	get_tree().call_group("player", "set_controls_enabled", false)
	figure.queue_free()
	if is_instance_valid(player):
		player.look_at_target(spot + Vector3(0.0, 1.5, 0.0), 0.45)
	await get_tree().create_timer(0.9).timeout
	get_tree().call_group("player", "set_controls_enabled", true)
	get_tree().call_group("hud", "show_message", mirror_line, message_seconds)


## Only mirrors render it, and it casts no shadow the player could see.
func _mirror_only(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = Mirror.MIRROR_ONLY_LAYER
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_mirror_only(child)


## StoryDirector.play_outro awaits this at the gate, before the black-screen captions:
## her camera swings down the highway to the truck.
func play_gate_beat() -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player == null or _truck == null or not _truck.visible:
		return
	EventManager.set_flag(FLAG_TRUCK_SEEN)
	player.look_at_target(_truck.global_position + Vector3(0.0, 1.0, 0.0), gate_look_seconds)
	await get_tree().create_timer(gate_look_seconds * 0.7).timeout
	get_tree().call_group("hud", "show_message", gate_caption, gate_hold_seconds + 1.0)
	await get_tree().create_timer(gate_hold_seconds).timeout
