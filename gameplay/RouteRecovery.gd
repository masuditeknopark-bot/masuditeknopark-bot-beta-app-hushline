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
		detour = probe
		detour_time = .36
		side *= -1.0
		path.clear()
		return detour
	path.clear()
	return Vector3.ZERO
