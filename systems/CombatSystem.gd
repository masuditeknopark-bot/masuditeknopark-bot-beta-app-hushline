extends RefCounted

static func clear_path(world: World3D, origin: Vector3, end: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(origin+Vector3.UP,end+Vector3.UP,1)
	return world.direct_space_state.intersect_ray(query).is_empty()

static func melee_target(actor: CharacterBody3D, facing: Vector3, reach: float):
	var closest: Node3D
	var best := reach
	for target in actor.get_tree().get_nodes_in_group("survivor_target"):
		var offset: Vector3 = target.global_position-actor.global_position
		var distance := offset.length()
		if distance > best or facing.dot(offset.normalized()) < .55 or target.health.current == 0:
			continue
		if clear_path(actor.get_world_3d(),actor.global_position,target.global_position):
			closest = target
			best = distance
	return closest

static func melee(actor: CharacterBody3D, facing: Vector3, reach: float, damage: int):
	var closest = melee_target(actor,facing,reach)
	if closest:
		closest.health.damage(damage)

# Sweep a corridor between two points, respecting floor height and solid cover.
static func line_targets(source: Node3D, start: Vector3, end: Vector3, radius: float) -> Array[Node3D]:
	var hits: Array[Node3D] = []
	for target in source.get_tree().get_nodes_in_group("survivor_target"):
		if target.health.current == 0:
			continue
		var center: Vector3 = target.global_position
		var closest := Geometry3D.get_closest_point_to_segment(center,start,end)
		var offset := center-closest
		if absf(offset.y) > 1.0 or Vector2(offset.x,offset.z).length() > radius:
			continue
		if clear_path(source.get_world_3d(),start,center):
			hits.append(target)
	hits.sort_custom(func(a: Node3D, b: Node3D):
		return start.distance_squared_to(a.global_position) < start.distance_squared_to(b.global_position))
	return hits
