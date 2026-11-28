class_name NavRoute
extends RefCounted
## Turns an NPC's waypoint list into a walkable path on the baked navmesh (NavBaker), so they
## go around walls, cars and props. Each leg between waypoints is pathed separately; the
## waypoints themselves (desk slots, room doors) are kept. No navmesh yet = straight legs.


static func expand(world: World3D, from: Vector3, points: PackedVector3Array) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	var start: Vector3 = from
	for point: Vector3 in points:
		out.append_array(leg(world, start, point))
		start = point
	return out


## Path from `from` to `to`, excluding `from`, ending exactly on `to` (x/z).
static func leg(world: World3D, from: Vector3, to: Vector3) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	if world != null:
		var map: RID = world.navigation_map
		if NavigationServer3D.map_get_iteration_id(map) > 0:
			var path: PackedVector3Array = NavigationServer3D.map_get_path(map, from, to, true)
			for i: int in range(1, path.size()):
				var p: Vector3 = path[i]
				p.y = to.y
				out.append(p)
	if out.is_empty() or Vector2(out[-1].x, out[-1].z).distance_to(Vector2(to.x, to.z)) > 0.05:
		out.append(to)
	else:
		out[-1] = to
	return out
