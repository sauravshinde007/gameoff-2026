class_name BusScenery
extends Node3D
## The world outside the bus window, built to match the motel's highway (dark asphalt, double
## yellow centre line, white edge lines, guardrail on posts) through dense forest.
## The bus never moves: the ground slides its texture (scroll_ground shader) and a pool of trees,
## guardrail posts and utility poles moves along +Z, wrapping back to the far end once it has
## passed. The bus drives along -Z in the right-hand lane; Amy's window looks out to +X.

const SCROLL_SHADER: Shader = preload("res://assets/shaders/scroll_ground.gdshader")

## Current speed (m/s). The bus ride tweens it to 0 when braking.
@export var speed: float = 16.0
## Road height under the bus floor (bus floor = 0).
@export var ground_y: float = -1.0
## Scenery spans z from -far_length (ahead) to +back_length (behind), then wraps. The fog hides
## everything past about 35 m, so this only needs to reach a little beyond it.
@export var far_length: float = 90.0
@export var back_length: float = 30.0
@export var seed_value: int = 7

@export_group("Road (as the motel highway)")
@export var grass_texture: Texture2D = preload("res://assets/textures/env/Grass001.png")
## Same flat colours as scenes/environment/modules/highway.tscn.
@export var asphalt_color: Color = Color(0.14, 0.14, 0.16)
@export var yellow_color: Color = Color(0.85, 0.7, 0.15)
@export var white_color: Color = Color(0.8, 0.8, 0.8)
@export var rail_color: Color = Color(0.5, 0.52, 0.55)
@export var post_color: Color = Color(0.3, 0.3, 0.32)
## Grass tint (assets/materials/grass.tres).
@export var grass_color: Color = Color(0.5, 0.52, 0.4)
## Double yellow centre line x; the road is road_width wide around it.
@export var centre_x: float = -2.8
@export var road_width: float = 8.4
## Guardrail on the window side, this far past the white edge line.
@export var guardrail_offset: float = 0.8
@export var guardrail_post_spacing: float = 4.0

@export_group("Forest")
@export var tree_scenes: Array[PackedScene] = []
## Trees on the window side, from forest_near (metres past the guardrail) to forest_far.
@export var tree_count: int = 170
@export var forest_near: float = 2.5
@export var forest_far: float = 45.0
## Trees on the far side of the road (seen only past the aisle, through the far windows).
@export var far_side_tree_count: int = 40
@export var tree_scale_range: Vector2 = Vector2(0.55, 1.15)
## Deeper trees get darker, like the motel's distant tree line.
@export var deep_tint: Color = Color(0.4, 0.46, 0.46)

@export_group("Poles")
## Utility poles, this far past the guardrail.
@export var pole_offset: float = 1.6
@export var pole_spacing: float = 42.0
@export var pole_height: float = 8.0
@export var pole_color: Color = Color(0.22, 0.18, 0.15)

var distance: float = 0.0

var _materials: Array[ShaderMaterial] = []
## Moving props: each entry {node, kind} (kind: &"near", &"far", &"fixed").
var _movers: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _rail_x: float


func _ready() -> void:
	_rng.seed = seed_value
	var length: float = far_length + back_length
	var mid_z: float = (back_length - far_length) * 0.5
	var half: float = road_width * 0.5
	_rail_x = centre_x + half + guardrail_offset
	_add_ground(Vector3(0.0, ground_y - 0.03, mid_z), Vector2(300.0, length), grass_texture, grass_color, 2.9)
	_add_strip(centre_x, road_width, asphalt_color, ground_y, length, mid_z)
	_add_strip(centre_x - 0.1, 0.1, yellow_color, ground_y + 0.01, length, mid_z)
	_add_strip(centre_x + 0.1, 0.1, yellow_color, ground_y + 0.01, length, mid_z)
	_add_strip(centre_x - half + 0.1, 0.1, white_color, ground_y + 0.01, length, mid_z)
	_add_strip(centre_x + half - 0.1, 0.1, white_color, ground_y + 0.01, length, mid_z)
	_add_rail(length, mid_z)
	_add_wires(length, mid_z)
	var post_mat: StandardMaterial3D = _flat(post_color)
	var z: float = back_length
	while z > -far_length:
		_add_fixed(_make_post(post_mat), Vector3(_rail_x, ground_y, z))
		z -= guardrail_post_spacing
	z = back_length
	while z > -far_length:
		_add_fixed(_make_pole(), Vector3(_rail_x + pole_offset, ground_y, z))
		z -= pole_spacing
	for i: int in tree_count:
		_add_tree(&"near")
	for i: int in far_side_tree_count:
		_add_tree(&"far")


func _process(delta: float) -> void:
	var step: float = speed * delta
	if step <= 0.0:
		return
	distance += step
	for mat: ShaderMaterial in _materials:
		mat.set_shader_parameter(&"scroll", distance)
	var length: float = far_length + back_length
	for m: Dictionary in _movers:
		var node: Node3D = m["node"]
		node.position.z += step
		if node.position.z > back_length:
			node.position.z -= length
			if m["kind"] != &"fixed":
				_place_tree(node, m["kind"], node.position.z)


func _flat(color: Color) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.metallic_specular = 0.1
	return mat


func _add_ground(pos: Vector3, size: Vector2, tex: Texture2D, tint: Color, tile: float) -> void:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SCROLL_SHADER
	mat.set_shader_parameter(&"albedo_texture", tex)
	mat.set_shader_parameter(&"tint", tint)
	mat.set_shader_parameter(&"tile_size", tile)
	_materials.append(mat)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.position = pos
	add_child(mi)


## Flat-coloured road and lines have no texture to slide; the passing posts sell the speed.
func _add_strip(x: float, width: float, color: Color, y: float, length: float, mid_z: float) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(width, length)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = _flat(color)
	mi.position = Vector3(x, y, mid_z)
	add_child(mi)


func _add_rail(length: float, mid_z: float) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.06, 0.2, length)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = _flat(rail_color)
	mi.position = Vector3(_rail_x, ground_y + 0.65, mid_z)
	add_child(mi)


## The wires look the same wherever they are, so they stay put while the poles move under them.
func _add_wires(length: float, mid_z: float) -> void:
	var mat: StandardMaterial3D = _flat(Color(0.05, 0.05, 0.05))
	for dx: float in [-0.6, 0.0, 0.6]:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.025, 0.025, length)
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(_rail_x + pole_offset + dx, ground_y + pole_height - 0.35, mid_z)
		add_child(mi)


func _add_fixed(node: Node3D, pos: Vector3) -> void:
	node.position = pos
	_movers.append({"node": node, "kind": &"fixed"})


func _make_post(mat: StandardMaterial3D) -> Node3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.1, 0.8, 0.1)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = mat
	mi.position.y = 0.4
	var root: Node3D = Node3D.new()
	root.add_child(mi)
	add_child(root)
	return root


func _make_pole() -> Node3D:
	var root: Node3D = Node3D.new()
	var mat: StandardMaterial3D = _flat(pole_color)
	var post: CylinderMesh = CylinderMesh.new()
	post.top_radius = 0.1
	post.bottom_radius = 0.14
	post.height = pole_height
	post.radial_segments = 6
	var post_mi: MeshInstance3D = MeshInstance3D.new()
	post_mi.mesh = post
	post_mi.material_override = mat
	post_mi.position.y = pole_height * 0.5
	root.add_child(post_mi)
	var arm: BoxMesh = BoxMesh.new()
	arm.size = Vector3(1.7, 0.12, 0.12)
	var arm_mi: MeshInstance3D = MeshInstance3D.new()
	arm_mi.mesh = arm
	arm_mi.material_override = mat
	arm_mi.position.y = pole_height - 0.45
	root.add_child(arm_mi)
	add_child(root)
	return root


func _add_tree(kind: StringName) -> void:
	if tree_scenes.is_empty():
		return
	var scene: PackedScene = tree_scenes[_rng.randi() % tree_scenes.size()]
	var tree: Node3D = scene.instantiate() as Node3D
	# Tint is read in the plant's _ready, so set it before adding. Deeper rows are darker.
	var depth: float = pow(_rng.randf(), 1.3)
	tree.set_meta(&"depth", depth)
	if tree is PsxFoliage:
		(tree as PsxFoliage).tint = Color.WHITE.lerp(deep_tint, depth)
		(tree as PsxFoliage).cull_distance = 60.0
	add_child(tree)
	_place_tree(tree, kind, _rng.randf_range(-far_length, back_length))
	_movers.append({"node": tree, "kind": kind})


func _place_tree(tree: Node3D, kind: StringName, z: float) -> void:
	var depth: float = tree.get_meta(&"depth", 0.5)
	var x: float
	if kind == &"far":
		x = centre_x - road_width * 0.5 - lerpf(3.0, 30.0, depth)
	else:
		x = _rail_x + lerpf(forest_near, forest_far, depth)
	var s: float = _rng.randf_range(tree_scale_range.x, tree_scale_range.y)
	tree.position = Vector3(x, ground_y, z + _rng.randf_range(-2.0, 2.0))
	tree.rotation.y = _rng.randf_range(0.0, TAU)
	tree.scale = Vector3.ONE * s
