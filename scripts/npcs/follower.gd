class_name Follower
extends Node3D
## A companion body that trails another NPC (story: Bob behind Jim). No record, no dialogue, no
## collision: it keeps a set offset from the target, walks while catching up, and goes when the
## target is gone.

const GUEST_SCENE: PackedScene = preload("res://scenes/npcs/guest.tscn")

## Offset in the target's local space (+X right, +Z behind).
@export var offset: Vector3 = Vector3(0.7, 0.0, 0.6)
@export var speed: float = 3.2
## Further than this from its spot, it snaps there (target teleported or spawned far away).
@export var snap_distance: float = 6.0

var target: Node3D
var _model: RetroModel
var _walking: bool = false


## Plain guest body with a tint, following `follow`. Add the result to the scene yourself.
static func create(follow: Node3D, tint: Color) -> Follower:
	var f: Follower = Follower.new()
	f.target = follow
	var guest: Node = GUEST_SCENE.instantiate()
	var body: RetroModel = guest.get_node("Model") as RetroModel
	var model_transform: Transform3D = body.transform
	guest.remove_child(body)
	guest.free()
	body.transform = model_transform
	body.tint = tint
	f.add_child(body)
	f._model = body
	return f


func _ready() -> void:
	if is_instance_valid(target):
		global_transform = target.global_transform.translated_local(offset)


func _process(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		queue_free()
		return
	visible = target.visible
	var spot: Vector3 = target.global_transform * offset
	var to_spot: Vector3 = spot - global_position
	to_spot.y = 0.0
	var dist: float = to_spot.length()
	if dist > snap_distance:
		global_position = spot
		dist = 0.0
	var moving: bool = dist > 0.08
	if moving:
		global_position = global_position.move_toward(Vector3(spot.x, global_position.y, spot.z),
				speed * delta)
		global_rotation.y = lerp_angle(global_rotation.y, atan2(-to_spot.x, -to_spot.z),
				clampf(10.0 * delta, 0.0, 1.0))
	else:
		global_rotation.y = lerp_angle(global_rotation.y, target.global_rotation.y,
				clampf(5.0 * delta, 0.0, 1.0))
	global_position.y = target.global_position.y
	if moving != _walking:
		_walking = moving
		_model.play(&"walk" if moving else &"idle", 0.2)
