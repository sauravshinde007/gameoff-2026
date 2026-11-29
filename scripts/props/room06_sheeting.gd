class_name Room06Sheeting
extends Node3D
## Plywood and plastic sheeting over the closed room's burst wall (story only). The loose lower
## flap of plastic stirs in the wind. Fresh tape marks a day when someone has been at it.

@export var flap_degrees: float = 6.0
@export var flap_speed: float = 1.3

@onready var flap: Node3D = $FlapPivot
@onready var fresh_tape: Node3D = $FreshTape

var _t: float = 0.0


func _ready() -> void:
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta * flap_speed
	flap.rotation.x = deg_to_rad(flap_degrees) * (0.6 * sin(_t) + 0.4 * sin(_t * 2.7))


## true = new, brighter tape over the old (someone re-taped the sheeting).
func set_fresh_tape(on: bool) -> void:
	fresh_tape.visible = on
