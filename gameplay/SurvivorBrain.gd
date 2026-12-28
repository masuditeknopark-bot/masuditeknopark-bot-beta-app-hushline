extends RefCounted

const Combat := preload("res://systems/CombatSystem.gd")
const ArenaRoutes := preload("res://maps/ArenaRoutes.gd")
const View := preload("res://systems/FighterView.gd")
const Roster := preload("res://characters/Roster.gd")
const NOOB := 0
const SOLDIER := 3
const CARETAKER := 4

var routes: RefCounted
var threat
var rng := RandomNumberGenerator.new()
var path := PackedVector3Array()
var running := false
var replan_left := 0.0
var alert_left := 0.0
var recovery := preload("res://gameplay/RouteRecovery.gd").new()
var danger := Vector3.ZERO
var visible := false
var think_left := 0.0
var reaction_left := .32
var juke_left := 0.0
var juke_delay := 0.0
var juke := Vector3.ZERO
var listen_delay := 0.0
var healing_target
var fooled := false

func steer(actor, delta: float) -> Vector3:
	if not is_instance_valid(threat) or actor.condition.is_stunned():
		running = false
		return Vector3.ZERO
	var start: Vector3 = actor.global_position
	var kit := Roster.PROFILES.find(actor.profile)
	var hidden: bool = threat.get("disguised") == true
	if hidden != fooled:
		fooled = hidden
		think_left = 0
		if hidden:
			visible = false
			alert_left = 0
			juke_left = 0
			path.clear()
			replan_left = 0
			if (kit == SOLDIER and actor.ability.casting in [0,1,2]) or (kit == CARETAKER and actor.ability.casting == 2):
				actor.ability.cancel()
	think_left -= delta
	reaction_left -= delta
	alert_left = maxf(0,alert_left-delta)
	juke_left -= delta
	juke_delay -= delta
	listen_delay -= delta
	if think_left <= 0:
		if not fooled:
			sense(actor,start,kit)
		think_left = rng.randf_range(.12,.22)

	if actor.juggernaut and not fooled:
		var gap := start.distance_to(threat.global_position)
		running = gap > 3.0
		replan_left -= delta
		if visible and gap < 1.7 and absf(start.y-threat.global_position.y)<1.0:
			actor.pivot.rotation.y = atan2(start.x-threat.global_position.x,start.z-threat.global_position.z)
			actor.controls.shiftlock = true
			return Vector3.ZERO
		actor.controls.shiftlock = false
		if replan_left <= 0:
			path = routes.route(start,threat.global_position)
			replan_left = rng.randf_range(.22,.38)
		return recovery.steer(actor,ArenaRoutes.heading(path,start),path,delta)
	var distance := start.distance_to(danger)
	var boosted: bool = actor.ability.boost_left > 0
	# Save a last sprint for close contact, and rest in cover.
	running = boosted or (alert_left > 0 and (distance < 7 or actor.stamina.current > 32))
	replan_left -= delta
	var cast: int = actor.ability.casting
	var engaging := visible and ((kit == SOLDIER and cast in [0,1]) or (kit == CARETAKER and cast == 2))
	var direction := ArenaRoutes.heading(path,start)
	if juke_left > 0 and start.y > .35 and not recovery.has_floor(actor,juke*.85):
		juke_left = 0
		replan_left = 0
	if juke_left > 0:
		direction = juke
	elif engaging or recovery.detour_time > 0:
		# Close-range casting and physical detours handle their own steering.
		path.clear()
		replan_left = 0
		direction = Vector3.ZERO
	elif replan_left <= 0 or (direction.is_zero_approx() and replan_left > .2):
		if alert_left > 0:
			plan_escape(actor,start)
		elif path.is_empty():
			plan_walk(start)
		replan_left = rng.randf_range(.5,.85) if not path.is_empty() else .15
		direction = ArenaRoutes.heading(path,start)
	direction = aim_cast(actor,kit,direction)
	direction = recovery.steer(actor,direction,path,delta)
	if boosted and not path.is_empty():
		# A Cola sprint can cross a corner in one tick. Land on the waypoint
		# instead of bouncing back and forth across it at a low tick rate.
		var step: float = actor.profile.get_meta("walk") * actor.profile.get_meta("cola_speed") * delta
		var offset := path[0]-start
		offset.y = 0
		direction = direction.limit_length(offset.length()/step)
	return direction

func sense(actor, start: Vector3, kit: int):
	var distance := start.distance_to(threat.global_position)
	visible = actor.condition.blind_left <= 0 and distance < 30 and Combat.clear_path(actor.get_world_3d(),start,threat.global_position)
	var tracked: bool = actor.ability.monitor_left > 0
	if actor.ability.hearing:
		var fighters: Array = actor.get_tree().get_nodes_in_group("survivor_target")
		fighters.append(threat)
		tracked = View.marked(actor,fighters).has(threat)
	var sensed := visible or tracked or distance < 3.5
	var nearest := distance if sensed else INF
	var old_danger := danger
	if sensed and distance < 16:
		danger = threat.global_position
	# A nearby delivery minion can be more urgent than the killer.
	for effect in actor.get_tree().get_nodes_in_group("network_effect"):
		if effect.get_meta("effect") != "courier":
			continue
		var gap := start.distance_to(effect.global_position)
		if gap < minf(nearest,9) and Combat.clear_path(actor.get_world_3d(),start,effect.global_position):
			danger = effect.global_position
			nearest = gap
	if nearest < 16:
		if alert_left <= 0 or old_danger.distance_squared_to(danger) > 9:
			replan_left = 0
		alert_left = 2.3
	if visible and not threat.condition.is_stunned():
		consider_juke(actor,distance)
	if reaction_left <= 0 and actor.ability.casting < 0:
		var slot := choose_skill(actor,kit,distance if sensed else INF)
		match slot:
			0: actor.controls.cast = true
			1: actor.controls.ghostcast = true
			2: actor.controls.colacast = true
			3: actor.controls.fourthcast = true

func consider_juke(actor, distance: float):
	if juke_delay > 0:
		return
	var impending: bool = threat.casting == 1 and threat.windup_left < .45 and distance < 14
	if not impending and (distance > 3.8 or rng.randf() > .36):
		return
	var away: Vector3 = actor.global_position-threat.global_position
	away.y = 0
	var side := away.normalized().cross(Vector3.UP)
	if rng.randf() < .5:
		side = -side
	for sign_value in [1,-1]:
		var probe: Vector3 = (side*sign_value + away.normalized()*.32).normalized()
		if actor.test_move(actor.global_transform.translated(Vector3.UP*.04),probe*2.0):
			continue
		if actor.global_position.y > .35 and not recovery.has_floor(actor,probe*.85):
			continue
		juke = probe
		juke_left = rng.randf_range(.3,.5)
		juke_delay = rng.randf_range(.95,1.65)
		path.clear()
		replan_left = 0
		break

func choose_skill(actor, kit: int, distance: float) -> int:
	if actor.ability.has_method("support_action"):
		return actor.ability.support_action(actor,threat)
	var cd = actor.ability.timers
	match kit:
		NOOB:
			if actor.ability.hearing:
				# A quick pulse, ending the speed penalty on the next decision.
				return 3
			if visible and distance < 9 and cd[0] == 0 and not actor.condition.is_invisible():
				return 0
			if distance > 6 and distance < 15 and cd[1] == 0 and actor.ability.boost_left == 0:
				return 1
			if cd[2] == 0 and distance > 7 and (actor.stamina.current < 55 or distance < 20):
				return 2
			if not visible and listen_delay <= 0 and alert_left <= 0 and actor.ability.boost_left <= 0:
				listen_delay = rng.randf_range(3,5)
				return 3
		SOLDIER:
			if visible and threat.condition.stun_left < .7:
				if distance < 3.4 and cd[0] == 0:
					return 0
				if distance < 4.5 and cd[1] == 0:
					return 1
				if distance > 4 and cd[2] == 0:
					return 2
			if cd[3] == 0 and distance > 12 and actor.health.current < actor.health.maximum:
				return 3
		CARETAKER:
			if distance <= float(actor.profile.get_meta("slice_radius")) and cd[2] == 0 and threat.condition.stun_left < .7:
				return 2
			if cd[0] == 0 and distance > 6:
				healing_target = find_patient(actor)
				if healing_target:
					return 0
			if cd[1] == 0 and not visible:
				return 1
	return -1

func find_patient(actor):
	var patient
	var most_damage := 0
	for ally in actor.get_tree().get_nodes_in_group("survivor_target"):
		var missing: int = ally.health.maximum-ally.health.current
		if missing > most_damage and actor.global_position.distance_squared_to(ally.global_position) <= 81:
			if ally == actor or Combat.clear_path(actor.get_world_3d(),actor.global_position,ally.global_position):
				most_damage = missing
				patient = ally
	return patient

func aim_cast(actor, kit: int, direction: Vector3) -> Vector3:
	var cast: int = actor.ability.casting
	var aim := direction
	actor.controls.shiftlock = false
	if kit == SOLDIER and cast in [0,1,2] and visible:
		actor.controls.shiftlock = true
		aim = threat.global_position-actor.global_position
		aim.y = 0
		if cast < 2 and juke_left <= 0:
			# Circle the target while winding up and stay inside the melee arc.
			var forward := aim.normalized()
			direction = forward*clampf(aim.length()-2.0,-1,1)+forward.cross(Vector3.UP)*.45
			direction = direction.limit_length()
		elif cast == 2:
			direction *= .45
	elif kit == CARETAKER:
		if cast == 2 and visible and juke_left <= 0:
			var gap: Vector3 = threat.global_position-actor.global_position
			gap.y = 0
			direction = gap.normalized()*clampf(gap.length()-3.4,-1,1)
		elif cast == 0 and is_instance_valid(healing_target) and healing_target != actor and healing_target.alive:
			aim = healing_target.global_position-actor.global_position
			actor.controls.shiftlock = true
			direction *= .35
	if aim.x*aim.x+aim.z*aim.z > .001:
		actor.pivot.rotation.y = atan2(-aim.x,-aim.z)
	return direction

func plan_escape(actor, start: Vector3):
	var away := start-danger
	away.y = 0
	away = Vector3.RIGHT if away.is_zero_approx() else away.normalized()
	var best := -INF
	# Include both flanks and a way back out of a dead end. Prefer paths
	# that immediately gain distance and break the killer's line of sight.
	for angle in [0,.55,-.55,1.15,-1.15,1.8,-1.8,PI]:
		var bearing := away.rotated(Vector3.UP,angle+rng.randf_range(-.15,.15))
		var route: PackedVector3Array = routes.route(start,start+bearing*rng.randf_range(7,11))
		if route.size() < 2 or start.distance_to(route[-1]) < 2:
			continue
		var first := ArenaRoutes.heading(route,start)
		if route.is_empty():
			continue
		var score := route[-1].distance_to(danger)+first.dot(away)*3.5
		if not Combat.clear_path(actor.get_world_3d(),danger,route[-1]):
			score += 4
		if score > best:
			best = score
			path = route

func plan_walk(start: Vector3):
	for i in 4:
		var candidate := start+Vector3.FORWARD.rotated(Vector3.UP,rng.randf_range(0,TAU))*rng.randf_range(5,11)
		var route: PackedVector3Array = routes.route(start,candidate)
		if route.size() >= 2 and start.distance_to(route[-1]) > 2:
			path = route
			return
