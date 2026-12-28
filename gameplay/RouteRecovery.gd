extends RefCounted

# The baked navigation mesh cannot predict a crowd or a corner cut during a chase.
# Probe at body size and make a short physical sidestep before requesting a new path.
var sample_origin := Vector3.ZERO
var sample_time := 0.0
var detour := Vector3.ZERO
var detour_time := 0.0
var side := 1.0

func steer(actor: CharacterBody3D, direction: Vector3, path: PackedVector3Array, delta: float) -> Vector3:
	if detour_time > 0.0:
		detour_time -= delta
		if actor.global_position.distance_squared_to(sample_origin) >= .75*.75:
			detour_time = 0
			path.clear()
			return Vector3.ZERO
		if detour_time <= 0.0:
			path.clear()
		return detour
	if direction.is_zero_approx() or not actor.is_on_floor():
		sample_time = 0
		return direction
	if sample_time == 0:
		sample_origin = actor.global_position
	sample_time += delta
	if sample_time < .65:
		return direction
	sample_time = 0
	if actor.global_position.distance_squared_to(sample_origin) > .35*.35:
		return direction
	var origin := actor.global_transform.translated(Vector3.UP*.04)
	var normal := actor.get_wall_normal() if actor.is_on_wall() else Vector3.ZERO
	for angle in [60, -60, 100, -100, 135, -135, 180]:
		var probe := direction.rotated(Vector3.UP,deg_to_rad(angle*side))
		if probe.dot(normal) < -.01 or actor.test_move(origin,probe*.85):
			continue
		# A clear sideways sweep can still lead over the edge of a landing.
		if not has_floor(actor,probe*.85):
			continue
		sample_origin = actor.global_position
		detour = probe
		detour_time = .36
		side *= -1.0
		path.clear()
		return detour
	path.clear()
	return Vector3.ZERO

func has_floor(actor: CharacterBody3D, offset: Vector3) -> bool:
	var foot := actor.global_position + offset
	var ray := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.75,foot-Vector3.UP*.75,1,[actor.get_rid()])
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.normal.y >= cos(actor.floor_max_angle)
