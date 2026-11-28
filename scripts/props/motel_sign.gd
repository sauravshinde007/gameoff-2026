extends Node3D
## Motel sign: the lettering dims and stutters together with the sign's FlickerLight.

## Brightness of the lettering while the light is fully off.
@export_range(0.0, 1.0) var dark_brightness: float = 0.08

@onready var _light: FlickerLight = $SignLight
@onready var _labels: Array[Label3D] = [$FrontMotel, $BackMotel]

var _base: Array[Color] = []
var _last_level: float = -1.0


func _ready() -> void:
	for label: Label3D in _labels:
		_base.append(label.modulate)


func _process(_delta: float) -> void:
	var level: float = _light.get_level()
	if is_equal_approx(level, _last_level):
		return
	_last_level = level
	var k: float = lerpf(dark_brightness, 1.0, level)
	for i: int in _labels.size():
		var c: Color = _base[i]
		_labels[i].modulate = Color(c.r * k, c.g * k, c.b * k, c.a)
