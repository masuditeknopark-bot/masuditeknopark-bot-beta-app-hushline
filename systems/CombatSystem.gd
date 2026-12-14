extends RefCounted

static func clear_path(world: World3D, origin: Vector3, end: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(origin+Vector3.UP,end+Vector3.UP,1)
	return world.direct_space_state.intersect_ray(query).is_empty()

static func melee(actor: CharacterBody3D, facing: Vector3, reach: float, damage: int):
	var closest
	var best := reach
	for target in actor.get_tree().get_nodes_in_group("survivor_target"):
		var offset: Vector3 = target.global_position-actor.global_position
		var distance := offset.length()
		if distance > best or facing.dot(offset.normalized()) < .55 or target.health.current == 0:
			continue
		if clear_path(actor.get_world_3d(),actor.global_position,target.global_position):
			closest = target
			best = distance
	if closest:
		closest.health.damage(damage)
