@tool
class_name BusInterior
extends Node3D
## Just enough bus for a seated view: floor, ceiling, both side walls with a window band and
## posts, and rows of double seats. Built from boxes at load (also in the editor). The bus
## faces -Z; Amy's window is on the right (+X, window_on_right) or left; the floor is y = 0.

@export var length: float = 13.0
## Bus spans z from front_z (ahead) to front_z + length.
@export var front_z: float = -9.6
@export var left_x: float = -2.02
@export var right_x: float = 0.62
## Amy's side: clear glass and the curtain go here; the far side gets darker glass.
@export var window_on_right: bool = true
@export var height: float = 2.3
@export var window_bottom: float = 0.95
@export var window_top: float = 1.85
@export var post_spacing: float = 1.15
## A window post sits here (just ahead of Amy's face, as in a real bus).
@export var post_anchor_z: float = -0.72
@export var row_spacing: float = 0.9
## Seat rows at z = row_anchor_z + k * row_spacing, inside the bus.
@export var row_anchor_z: float = 0.0
@export var seat_width: float = 0.88
## Gap between the window wall and the left seat pair.
@export var seat_wall_gap: float = 0.05

@export_group("Colours")
@export var wall_color: Color = Color(0.62, 0.63, 0.62)
@export var floor_color: Color = Color(0.17, 0.17, 0.18)
@export var ceiling_color: Color = Color(0.74, 0.74, 0.72)
@export var seat_color: Color = Color(0.13, 0.18, 0.38)
@export var seat_shell_color: Color = Color(0.5, 0.52, 0.53)
@export var post_color: Color = Color(0.22, 0.23, 0.24)
@export var curtain_color: Color = Color(0.12, 0.24, 0.5)
@export var glass_color: Color = Color(0.75, 0.82, 0.8, 0.1)
@export var far_glass_color: Color = Color(0.45, 0.5, 0.5, 0.55)

var _mats: Dictionary = {}


func _ready() -> void:
	_build()


func _build() -> void:
	for c: Node in get_children():
		c.queue_free()
	var mid_z: float = front_z + length * 0.5
	var width: float = right_x - left_x
	var mid_x: float = (left_x + right_x) * 0.5
	_box(Vector3(width, 0.05, length), Vector3(mid_x, -0.025, mid_z), floor_color)
	_box(Vector3(width, 0.05, length), Vector3(mid_x, height, mid_z), ceiling_color)
	_box(Vector3(width, height, 0.08), Vector3(mid_x, height * 0.5, front_z), wall_color)
	_box(Vector3(width, height, 0.08), Vector3(mid_x, height * 0.5, front_z + length), wall_color)
	for side: float in [left_x, right_x]:
		var out: float = -1.0 if side == left_x else 1.0
		_box(Vector3(0.08, window_bottom, length), Vector3(side + out * 0.04, window_bottom * 0.5, mid_z), wall_color)
		var upper: float = height - window_top
		_box(Vector3(0.08, upper, length), Vector3(side + out * 0.04, window_top + upper * 0.5, mid_z), wall_color)
		# Sill and luggage rack lip.
		_box(Vector3(0.14, 0.04, length), Vector3(side - out * 0.03, window_bottom, mid_z), post_color)
		_box(Vector3(0.3, 0.05, length), Vector3(side - out * 0.15, window_top + 0.05, mid_z), seat_shell_color)
		var near_side: float = right_x if window_on_right else left_x
		var glass: Color = glass_color if side == near_side else far_glass_color
		_box(Vector3(0.01, window_top - window_bottom, length),
				Vector3(side + out * 0.02, (window_top + window_bottom) * 0.5, mid_z), glass, true)
		var z: float = post_anchor_z
		while z > front_z:
			z -= post_spacing
		z += post_spacing
		while z < front_z + length:
			_box(Vector3(0.1, window_top - window_bottom, 0.08),
					Vector3(side, (window_top + window_bottom) * 0.5, z), post_color)
			z += post_spacing
	# Curtain bunched at the post just ahead of Amy.
	var curtain_x: float = right_x - 0.06 if window_on_right else left_x + 0.06
	_box(Vector3(0.05, window_top - window_bottom + 0.05, 0.14),
			Vector3(curtain_x, (window_top + window_bottom) * 0.5, post_anchor_z + 0.15), curtain_color)
	var rz: float = row_anchor_z
	while rz - row_spacing > front_z + 0.6:
		rz -= row_spacing
	while rz < front_z + length - 0.5:
		_seat(left_x + seat_wall_gap + seat_width * 0.5, rz)
		_seat(right_x - seat_wall_gap - seat_width * 0.5, rz)
		rz += row_spacing


## One double seat facing -Z; z is the middle of the cushion.
func _seat(x: float, z: float) -> void:
	_box(Vector3(seat_width, 0.1, 0.44), Vector3(x, 0.38, z), seat_color)
	_box(Vector3(seat_width, 0.62, 0.1), Vector3(x, 0.74, z + 0.25), seat_color)
	# Plastic shell on the back of the seat (what the passenger behind looks at).
	_box(Vector3(seat_width + 0.02, 0.56, 0.04), Vector3(x, 0.72, z + 0.32), seat_shell_color)
	_box(Vector3(seat_width + 0.04, 0.06, 0.14), Vector3(x, 1.06, z + 0.26), seat_shell_color)
	_box(Vector3(0.08, 0.33, 0.08), Vector3(x, 0.165, z), post_color)


func _box(size: Vector3, pos: Vector3, color: Color, transparent: bool = false) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color, transparent)
	mi.position = pos
	if transparent:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _mat(color: Color, transparent: bool) -> StandardMaterial3D:
	if _mats.has(color):
		return _mats[color]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9 if not transparent else 0.15
	mat.metallic_specular = 0.2
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[color] = mat
	return mat
