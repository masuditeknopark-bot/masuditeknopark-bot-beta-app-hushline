extends RefCounted

static func clear_path(world: World3D, origin: Vector3, end: Vector3) -> bool:
	return clear_ray(world,origin+Vector3.UP,end+Vector3.UP)

static func clear_ray(world: World3D, origin: Vector3, end: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(origin,end,1)
	return world.direct_space_state.intersect_ray(query).is_empty()

static func target_capsule(target: CharacterBody3D) -> CollisionShape3D:
	for child in target.get_children():
		if child is CollisionShape3D and child.shape is CapsuleShape3D and not child.disabled:
			return child
	return null

static func melee_target(actor: CharacterBody3D, facing: Vector3, reach: float, team := "survivor_target", height_limit := 1.1):
	if team == "survivor_target" or team == "killer_target":
		actor.get_tree().call_group("combat_debug","melee",actor.global_position+Vector3.UP,facing,reach)
	var closest: Node3D
	var best := INF
	for target in actor.get_tree().get_nodes_in_group(team):
		var capsule := target_capsule(target)
		if capsule == null or target.health.current == 0:
			continue
		var offset := capsule.global_position-(actor.global_position+Vector3.UP)
		var horizontal := Vector3(offset.x,0,offset.z)
		var radius: float = capsule.shape.radius
		var distance := offset.length()
		if distance-radius > reach or distance >= best or absf(offset.y)>height_limit:
			continue
		if not horizontal.is_zero_approx() and facing.dot(horizontal.normalized()) < .55:
			continue
		if clear_ray(actor.get_world_3d(),actor.global_position+Vector3.UP,capsule.global_position):
			closest = target
			best = distance
	return closest

static func melee(actor: CharacterBody3D, facing: Vector3, reach: float, damage: int):
	var closest = melee_target(actor,facing,reach)
	if closest:
		closest.health.damage(damage)

# Compare the swept weapon segment to the actual vertical capsule, including crouch height.
static func line_targets(source: Node3D, start: Vector3, end: Vector3, radius: float, team := "survivor_target", through_walls := false) -> Array[Node3D]:
	var hits: Array[Node3D] = []
	var attack_start := start+Vector3.UP*.85
	var attack_end := end+Vector3.UP*.85
	if attack_start.distance_squared_to(attack_end)<.000001:
		return hits
	if team != "survivor_decoy":
		source.get_tree().call_group("combat_debug","sweep",attack_start,attack_end,radius)
	for target in source.get_tree().get_nodes_in_group(team):
		var capsule := target_capsule(target)
		if capsule == null or target.health.current == 0:
			continue
		var body: CapsuleShape3D = capsule.shape
		var center := capsule.global_position
		var axis := Vector3.UP*maxf(0,body.height*.5-body.radius)
		var nearest := Geometry3D.get_closest_points_between_segments(attack_start,attack_end,center-axis,center+axis+Vector3.UP*.0001)
		if nearest[0].distance_to(nearest[1]) > radius+body.radius:
			continue
		if through_walls or clear_ray(source.get_world_3d(),attack_start,nearest[1]):
			hits.append(target)
	hits.sort_custom(func(a: Node3D, b: Node3D):
		return start.distance_squared_to(a.global_position) < start.distance_squared_to(b.global_position))
	return hits
