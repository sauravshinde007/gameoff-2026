extends Camera3D
## Title-screen camera: low angle looking up at the motel sign, held perfectly still.

## World point the camera looks at. Left of the sign so the sign sits right of the menu.
@export var look_target: Vector3 = Vector3(-13.0, 4.6, 8.6)

func _ready() -> void:
	look_at(look_target, Vector3.UP)
