extends RefCounted

const Combat := preload("res://systems/CombatSystem.gd")
const ArenaRoutes := preload("res://maps/ArenaRoutes.gd")

var routes: RefCounted
var threat: Node3D
var rng := RandomNumberGenerator.new()
var path := PackedVector3Array()
var running := false
var replan_left := 0.0
var alert_left := 0.0

func steer(actor: CharacterBody3D, delta: float) -> Vector3:
	if not is_instance_valid(threat):
		return Vector3.ZERO
	var start := actor.global_position
	var danger := threat.global_position
	var distance := start.distance_to(danger)
	if distance < 3.5 or (distance < 14.0 and Combat.clear_path(actor.get_world_3d(),start,danger)):
		if alert_left == 0:
			replan_left = 0
		alert_left = 2.5
	else:
		alert_left = maxf(0.0,alert_left-delta)
	running = alert_left > 0.0
	replan_left -= delta
	var heading := ArenaRoutes.heading(path,start)
	if replan_left <= 0:
		if running:
			plan_escape(actor,danger)
			replan_left = .12 if path.is_empty() else rng.randf_range(.55,.85)
		elif path.is_empty():
			plan_walk(start)
			replan_left = rng.randf_range(1.4,2.4)
		else:
			replan_left = .7
		heading = ArenaRoutes.heading(path,start)
	return heading

func plan_escape(actor: CharacterBody3D, danger: Vector3):
	var start := actor.global_position
	var away := start-danger
	away.y = 0
	away = Vector3.RIGHT if away.is_zero_approx() else away.normalized()
	var best := -INF
	for i in 7:
		var angle := (i-3)*.50+rng.randf_range(-.1,.1)
		var candidate := start+away.rotated(Vector3.UP,angle)*rng.randf_range(6.0,10.0)
		var route: PackedVector3Array = routes.route(start,candidate)
		if route.size() < 2 or start.distance_to(route[-1]) < 2.0:
			continue
		var first := ArenaRoutes.heading(route.duplicate(),start)
		var score := route[-1].distance_to(danger)+first.dot(away)*2.5
		if not Combat.clear_path(actor.get_world_3d(),danger,route[-1]):
			score += 2.0
		if score > best:
			best = score
			path = route

func plan_walk(start: Vector3):
	for i in 4:
		var candidate := start+Vector3.FORWARD.rotated(Vector3.UP,rng.randf_range(0,TAU))*rng.randf_range(3,7)
		var route: PackedVector3Array = routes.route(start,candidate)
		if route.size() >= 2 and start.distance_to(route[-1]) > 1.5:
			path = route
			return
