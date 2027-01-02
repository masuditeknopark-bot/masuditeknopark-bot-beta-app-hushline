extends Node

const Combat := preload("res://systems/CombatSystem.gd")
const Routes := preload("res://maps/ArenaRoutes.gd")
var actor
var survivor
var routes: RefCounted
var skills_enabled := true
var refresh_left := 0.0
var path := PackedVector3Array()
var target: Node3D
var last_seen := Vector3.ZERO
var turn := 0
var recovery := preload("res://gameplay/RouteRecovery.gd").new()

func can_track(candidate) -> bool:
	if not is_instance_valid(candidate) or candidate.is_queued_for_deletion():
		return false
	if candidate.is_in_group("survivor_decoy"):
		return true
	return candidate.is_in_group("survivor_target") and candidate.health.current>0 and (
		not candidate.condition.is_invisible() or candidate.reveal_left>0)

func choose_target() -> Node3D:
	if actor.condition.blind_left > 0:
		return null
	var chosen: Node3D
	var best := INF
	var start: Vector3 = actor.global_position
	for candidate in get_tree().get_nodes_in_group("survivor_target"):
		if not can_track(candidate):
			continue
		# Prefer a chase already in progress to changing direction every time paths cross.
		var score := start.distance_to(candidate.global_position)
		if candidate == target:
			score -= 1.5
		if not Combat.clear_path(actor.get_world_3d(),start,candidate.global_position):
			score += 4.0
		if score < best:
			chosen = candidate
			best = score
	for decoy in get_tree().get_nodes_in_group("survivor_decoy"):
		var distance := start.distance_to(decoy.global_position)
		if distance < minf(12.0,best+3.0) and can_track(decoy) and Combat.clear_path(actor.get_world_3d(),start,decoy.global_position):
			chosen = decoy
			best = distance-3.0
	return chosen

func _physics_process(delta: float):
	if not is_instance_valid(actor) or not actor.alive:
		return
	if actor.condition.is_stunned() or actor.condition.blind_left > 0:
		actor.controls.stick = Vector2.ZERO
		actor.controls.fast = false
		refresh_left = 0
		return
	refresh_left -= delta
	var start: Vector3 = actor.global_position
	if refresh_left <= 0:
		target = choose_target()
		if is_instance_valid(target):
			last_seen = target.global_position
		path = routes.route(start,last_seen)
		refresh_left = .18
	var direction := Routes.heading(path,start)
	var target_valid := can_track(target)
	var distance := start.distance_to(target.global_position) if target_valid else INF
	var azure_skill: bool = actor.has_method("choose_azure_skill")
	var dimensional: bool = actor.has_method("cast_tether")
	var clear_target: bool = target_valid and Combat.clear_path(actor.get_world_3d(),start,target.global_position)
	var visible_target: bool = clear_target and (distance<17 or azure_skill)
	var phase_attack: bool = skills_enabled and target_valid and not clear_target and (
		(dimensional and (actor.timers[1]<=0 or actor.timers[2]<=0 or actor.casting in [1,2]))
		or (azure_skill and actor.golem and (actor.timers[2]<=0 or actor.casting==2) and distance<=actor.UNEARTHING_RANGE))
	var face := direction
	if phase_attack:
		face = start.direction_to(target.global_position)
	if visible_target:
		face = start.direction_to(target.global_position)
		if distance <= 1.55:
			direction = Vector3.ZERO
		elif direction.is_zero_approx() and distance < 3 and absf(start.y-target.global_position.y)<.35 and start.y<.35:
			direction = Vector3(face.x,0,face.z).normalized()
	if Vector2(face.x,face.z).length_squared()>.01:
		actor.pivot.rotation.y = atan2(-face.x,-face.z)
	if actor.dash_left <= 0.0:
		direction = recovery.steer(actor,direction,path,delta)
	var local := direction.rotated(Vector3.UP,-actor.pivot.rotation.y)
	actor.controls.stick = Vector2(local.x,local.z)
	actor.controls.fast = distance>3.1 and distance<19
	if actor.casting >= 0 or actor.dash_left > 0:
		return
	if skills_enabled and actor.profile.resource_name == "Noli" and not visible_target and actor.timers[3] <= 0:
		actor.controls.killer_requests.append(3)
		return
	if skills_enabled and actor.has_method("order_delivery"):
		if actor.recast_left > 0:
			if visible_target: actor.controls.killer_requests.append(2)
		elif visible_target and distance <= 1.85 and actor.timers[0] <= 0:
			actor.controls.killer_requests.append(0)
		elif visible_target and distance >= 5 and distance <= 12 and actor.timers[5] <= 0:
			actor.controls.killer_requests.append(5)
		elif target_valid and distance < 25 and actor.timers[1] <= 0:
			actor.pivot.rotation.y = atan2(start.x-target.global_position.x,start.z-target.global_position.z)
			actor.controls.killer_requests.append(1)
		elif visible_target and distance > 3 and actor.timers[2] <= 0:
			actor.controls.killer_requests.append(2)
		elif target_valid and distance > 4 and actor.timers[3] <= 0:
			actor.controls.killer_requests.append(3)
		return
	if skills_enabled and actor.has_method("stalker_bot"):
		var choice: int = actor.stalker_bot(distance,visible_target)
		if choice >= 0: actor.controls.killer_requests.append(choice)
		return
	if skills_enabled and actor.has_method("flower_bot"):
		var pick: int = actor.flower_bot(distance)
		if pick>=0:
			actor.controls.killer_requests.append(pick)
		return
	if skills_enabled and actor.has_method("choose_rochas_skill"):
		var rochas_slot: int = actor.choose_rochas_skill(distance,clear_target)
		if rochas_slot>=0:
			actor.controls.killer_requests.append(rochas_slot)
		return
	if skills_enabled and azure_skill:
		var slot: int = actor.choose_azure_skill(distance,visible_target)
		if slot >= 0:
			actor.controls.killer_requests.append(slot)
		return
	if skills_enabled and actor.has_method("record_death") and not actor.remains.is_empty():
		actor.controls.killer_requests.append(4)
	if skills_enabled and visible_target and distance >= 5.0 and distance <= 12.0 and actor.profile.has_meta("demonic_duration") and actor.timers[3] <= 0:
		actor.controls.killer_requests.append(3)
		return
	if visible_target and distance<2.35:
		if actor.timers[0] <= .00001:
			actor.controls.killer_requests.append(0)
		return
	if not skills_enabled or not target_valid:
		return
	if phase_attack and dimensional:
		actor.controls.killer_requests.append(1 if actor.timers[1]<=0 else 2)
		return
	var can_scout: bool = actor.profile.has_meta("reveal_duration")
	if visible_target and distance>3 and distance<11:
		if actor.timers[1]<=.00001:
			actor.controls.killer_requests.append(1)
		elif actor.timers[2]<=.00001:
			actor.controls.killer_requests.append(2)
	elif distance<15 and not visible_target and can_scout:
		if actor.timers[5]<=.00001:
			actor.controls.killer_requests.append(5)
		elif actor.timers[2]<=.00001:
			actor.controls.killer_requests.append(2)
	elif actor.profile.has_meta("portal_count") and distance>8 and turn%68==0:
		actor.controls.killer_requests.append(3)
	turn += 1
