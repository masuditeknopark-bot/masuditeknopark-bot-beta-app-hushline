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

func choose_target() -> Node3D:
	var chosen: Node3D = null if survivor.condition.is_invisible() else survivor
	var best := 12.0
	for decoy in get_tree().get_nodes_in_group("survivor_decoy"):
		var distance: float = actor.global_position.distance_to(decoy.global_position)
		if distance<best and Combat.clear_path(actor.get_world_3d(),actor.global_position,decoy.global_position):
			chosen = decoy
			best = distance
	return chosen

func _physics_process(delta: float):
	refresh_left -= delta
	if refresh_left <= 0:
		target = choose_target()
		if is_instance_valid(target):
			last_seen = target.global_position
		path = routes.route(actor.global_position,last_seen)
		refresh_left = .18
	var direction := Routes.heading(path,actor.global_position)
	var start: Vector3 = actor.global_position
	var target_valid: bool = is_instance_valid(target) and not (target==survivor and survivor.condition.is_invisible())
	var distance: float = start.distance_to(target.global_position) if target_valid else INF
	var visible_target: bool = target_valid and distance<17 and Combat.clear_path(actor.get_world_3d(),start,target.global_position)
	var face := direction
	if visible_target:
		face = start.direction_to(target.global_position)
	if Vector2(face.x,face.z).length_squared()>.01:
		actor.pivot.rotation.y = atan2(-face.x,-face.z)
	var local := direction.rotated(Vector3.UP,-actor.pivot.rotation.y)
	actor.controls.stick = Vector2(local.x,local.z) if distance>1.55 else Vector2.ZERO
	actor.controls.fast = distance>3.1 and distance<19
	if actor.condition.is_stunned():
		return
	if visible_target and distance<2.1:
		if target!=survivor and actor.timers[0]<=.00001:
			target.queue_free()
			actor.timers[0] = actor.profile.get_meta("cooldowns")[0]
			actor.swing_heading = face
			actor.swing_left = actor.SWING_TIME
			return
		actor.controls.killer_requests.append(0)
		return
	if not skills_enabled or not target_valid:
		return
	if visible_target and distance>3 and distance<11:
		if actor.timers[1]<=.00001:
			actor.controls.killer_requests.append(1)
		elif actor.timers[2]<=.00001:
			actor.controls.killer_requests.append(2)
	elif distance<15 and not visible_target and actor.profile.resource_name=="Bara":
		if actor.timers[3]<=.00001:
			actor.controls.killer_requests.append(3)
		elif actor.timers[2]<=.00001:
			actor.controls.killer_requests.append(2)
	elif actor.profile.resource_name=="4Dimensional" and distance>8 and turn%68==0:
		actor.controls.killer_requests.append(3)
	turn += 1
