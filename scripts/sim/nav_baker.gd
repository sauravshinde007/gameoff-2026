class_name NavBaker
extends NavigationRegion3D
## Bakes the walkable navmesh at runtime, once CsgBaker has merged the level geometry.
## Source = every static collider on `collision_mask` under the scene root (walls, cars, props).
## Door leaves are left out of the bake, so doorways stay walkable: NPCs open doors as they pass.
## NPC walks ask NavRoute for paths on this mesh; until it is baked they walk straight lines.

signal baked

@export var cell_size: float = 0.1
@export var cell_height: float = 0.05
@export var agent_radius: float = 0.3
@export var agent_height: float = 1.7
@export var agent_max_climb: float = 0.35
@export var agent_max_slope: float = 40.0
@export var collision_mask: int = 1
## Only geometry inside this box is baked (the motel grounds, not the far highway backdrop).
@export var bake_bounds: AABB = AABB(Vector3(-50.0, -2.0, -50.0), Vector3(100.0, 10.0, 90.0))


func _ready() -> void:
	var map: RID = get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(map, cell_size)
	NavigationServer3D.map_set_cell_height(map, cell_height)
	var csg: Node = get_parent().get_node_or_null("CsgBaker")
	if csg != null and csg.get("enabled") == true and csg.has_signal(&"finished"):
		await csg.finished
	else:
		for i: int in 4:
			await get_tree().physics_frame
	_bake()


func _bake() -> void:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.cell_size = cell_size
	mesh.cell_height = cell_height
	mesh.agent_radius = agent_radius
	mesh.agent_height = agent_height
	mesh.agent_max_climb = agent_max_climb
	mesh.agent_max_slope = agent_max_slope
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = collision_mask
	mesh.filter_baking_aabb = bake_bounds
	# Door leaves would wall off every doorway: hide their collision while the geometry is read.
	var leaves: Array[CSGShape3D] = []
	for node: Node in get_parent().find_children("*", "Node3D", true, false):
		if node is Door:
			_collect_leaves(node, leaves)
	for leaf: CSGShape3D in leaves:
		leaf.use_collision = false
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, get_parent())
	for leaf: CSGShape3D in leaves:
		leaf.use_collision = true
	NavigationServer3D.bake_from_source_geometry_data_async(mesh, source, func() -> void:
		navigation_mesh = mesh
		baked.emit())


func _collect_leaves(door: Node, out: Array[CSGShape3D]) -> void:
	var leaf: CSGShape3D = door.get_node_or_null("Hinge/Leaf") as CSGShape3D
	if leaf != null and leaf.use_collision and not out.has(leaf):
		out.append(leaf)
