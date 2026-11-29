class_name BusRide
extends Node3D
## Seated bus ride before a story day: Amy looks out of the window while her thoughts play
## through DialogueManager (DialogueBox: typed text, click/E to advance), the bus brakes at the
## stop, then the main scene shows its "DAY n" caption and starts the day at the gate.
## Hold Space to skip the whole ride.
## Which ride: SaveGame.ride_day's StoryDayData.intro_ride (default_ride when run on its own).

const MAIN_SCENE: String = "res://scenes/main.tscn"

## Used when the scene is run directly from the editor.
@export var default_ride: BusRideData
@export var default_day: int = 1
@export var mouse_sensitivity: float = 0.0025
## Look limits relative to the front of the bus. Negative yaw = towards the window (right side).
## Looking out of the window: yaw between yaw_min and yaw_max_level.
@export var yaw_min_degrees: float = -135.0
@export var yaw_max_level_degrees: float = -55.0
## Looking down at the lap the view may turn further forward, up to this yaw.
@export var yaw_max_down_degrees: float = -5.0
## Pitch where the extra forward turn starts, and where it is fully allowed.
@export var lap_pitch_start_degrees: float = -25.0
@export var lap_pitch_full_degrees: float = -50.0
@export var pitch_min_degrees: float = -72.0
@export var pitch_max_degrees: float = 18.0
## Where she looks when the ride fades in.
@export var start_yaw_degrees: float = -80.0
@export var start_pitch_degrees: float = -4.0
@export var skip_hold_seconds: float = 1.0
## Black screen before the ride fades in.
@export var boot_hold_seconds: float = 1.0
@export var fade_in_seconds: float = 2.5
@export var end_fade_seconds: float = 2.0
## Road judder on the camera (metres) at full speed, and how fast it shakes.
@export var bump_strength: float = 0.012
@export var bump_frequency: float = 9.0
## Slow side-to-side lean of the bus (degrees of roll).
@export var sway_degrees: float = 0.6

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var scenery: BusScenery = $Scenery
@onready var body: Node3D = $Body
@onready var skip_hint: Control = %SkipHint
@onready var screen_fade: ScreenFade = $ScreenFade
@onready var day_night: DayNight = $DayNight

var _ride: BusRideData
var _day: int = 1
var _yaw: float = 0.0
var _pitch: float = 0.0
var _skip_held: float = 0.0
var _leaving: bool = false
var _riding: bool = false
var _time: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()
var _camera_base: Vector3


func _ready() -> void:
	_day = SaveGame.ride_day if SaveGame.ride_day > 0 else default_day
	SaveGame.ride_day = 0
	_ride = SaveGame.intro_ride_for(_day)
	if _ride == null:
		_ride = default_ride
	skip_hint.modulate.a = 0.0
	_camera_base = camera.position
	_noise.frequency = 1.0
	_rest_arms()
	_yaw = deg_to_rad(start_yaw_degrees)
	_pitch = deg_to_rad(start_pitch_degrees)
	_apply_look()
	screen_fade.set_black()
	if _ride == null:
		_go_to_main.call_deferred()
		return
	if _ride.lighting_preset != null:
		day_night.apply(_ride.lighting_preset)
	AudioManager.set_ambience(_ride.ambience)
	scenery.speed = _ride.drive_speed
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_play()


## The sit animation holds the arms out; SeatedArms lowers them onto the lap.
func _rest_arms() -> void:
	for node: Node in body.find_children("*", "Skeleton3D", true, false):
		var arms: SeatedArms = SeatedArms.new()
		arms.name = "SeatedArms"
		node.add_child(arms)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event
		_yaw -= motion.relative.x * mouse_sensitivity
		_pitch -= motion.relative.y * mouse_sensitivity
		_apply_look()
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	_time += delta
	var drive: float = scenery.speed / maxf(_ride.drive_speed, 0.01) if _ride != null else 0.0
	var jolt: float = _noise.get_noise_1d(_time * bump_frequency) * bump_strength * drive
	camera.position = _camera_base + Vector3(0.0, jolt, 0.0)
	camera.rotation.z = deg_to_rad(sway_degrees) * sin(_time * 0.7) * drive
	_update_skip(delta)


## Only the window and her own lap: the further she looks down, the more she may turn forward.
func _apply_look() -> void:
	_pitch = clampf(_pitch, deg_to_rad(pitch_min_degrees), deg_to_rad(pitch_max_degrees))
	var down: float = inverse_lerp(deg_to_rad(lap_pitch_start_degrees), deg_to_rad(lap_pitch_full_degrees), _pitch)
	var yaw_max: float = deg_to_rad(lerpf(yaw_max_level_degrees, yaw_max_down_degrees,
			smoothstep(0.0, 1.0, clampf(down, 0.0, 1.0))))
	_yaw = clampf(_yaw, deg_to_rad(yaw_min_degrees), yaw_max)
	head.rotation = Vector3(0.0, _yaw, 0.0)
	camera.rotation.x = _pitch


func _update_skip(delta: float) -> void:
	if not _riding or _leaving:
		return
	_skip_held = _skip_held + delta if Input.is_physical_key_pressed(KEY_SPACE) else 0.0
	skip_hint.modulate.a = 0.35 + 0.65 * clampf(_skip_held / skip_hold_seconds, 0.0, 1.0)
	if _skip_held >= skip_hold_seconds:
		_go_to_main()


func _play() -> void:
	await _wait(boot_hold_seconds)
	_riding = true
	await screen_fade.fade_in(fade_in_seconds)
	await _wait(_ride.thoughts_delay)
	if _leaving:
		return
	await _talk(_ride.thoughts)
	if _leaving:
		return
	var brake: Tween = create_tween()
	brake.tween_property(scenery, "speed", 0.0, _ride.brake_seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _wait(1.0)
	await _talk(_ride.arrival)
	if _leaving:
		return
	if brake.is_running():
		await brake.finished
	await _wait(_ride.stop_hold_seconds)
	_go_to_main()


## Plays a dialogue through DialogueManager and waits for the player to click through it.
func _talk(data: DialogueData) -> void:
	if data == null or _leaving:
		return
	DialogueManager.start(data)
	while DialogueManager.is_active() and not _leaving:
		await DialogueManager.dialogue_finished


## Waits on a tween bound to this node, so nothing resumes after the scene is gone.
func _wait(seconds: float) -> void:
	await create_tween().tween_interval(maxf(seconds, 0.01)).finished


func _go_to_main() -> void:
	if _leaving:
		return
	_leaving = true
	skip_hint.modulate.a = 0.0
	if DialogueManager.is_active():
		DialogueManager.skip()
	await screen_fade.fade_out(end_fade_seconds)
	DialogueManager.reset()
	AudioManager.set_ambience(&"")
	get_tree().change_scene_to_file(MAIN_SCENE)
