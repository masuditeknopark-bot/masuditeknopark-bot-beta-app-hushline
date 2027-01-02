extends "res://gameplay/KillerController.gd"

const InfectionWave := preload("res://gameplay/InfectionWave.gd")
const PhasePortal := preload("res://gameplay/PhasePortal.gd")
const Visuals := preload("res://scripts/EffectVisuals.gd")
const PORTAL_RADIUS := 1.4
var portals: Array[Node3D] = []
var remains: Array[Vector3] = []
var inside_portal := false

# Encode action and normalized phase in the same two-unit bands used by AvatarReplica.
var flourish := -1
var flourish_left := 0.0
var flourish_duration := 0.0

func start_flourish(slot: int, duration: float):
	if avatar.get_meta("hacklord",false):
		flourish = slot
		flourish_duration = duration
		flourish_left = duration

func swing_progress() -> float:
	if not avatar.get_meta("hacklord",false) or condition.is_stunned():
		return super.swing_progress()
	if casting >= 0:
		return 2.0*(casting+1)+.68*(1.0-windup_left/windups[casting])
	if flourish_left > 0:
		var start := .68 if flourish <= 2 else 0.0
		return 2.0*(flourish+1)+lerpf(start,1.0,1.0-flourish_left/flourish_duration)
	return 1.0

func record_death(at: Vector3):
	remains.append(at)
	if position.distance_to(at) <= float(profile.get_meta("tag_range")) + .5:
		start_flourish(6,1.12)

func entity_status() -> String:
	var text := "ENTITY4  ×%d" % remains.size()
	if condition.haste_left > 0:
		text += "   SPEED II  %.1f" % condition.haste_left
	return text

func resolve_swing():
	super.resolve_swing()
	var reach: float = profile.get_meta("tag_range")
	for portal in portals:
		if not is_instance_valid(portal) or portal.is_queued_for_deletion():
			continue
		var offset: Vector3 = portal.global_position-global_position
		if offset.length() <= reach and (offset.length()<.45 or offset.normalized().dot(swing_heading)>.55) and Combat.clear_path(get_world_3d(),global_position,portal.global_position):
			portal.queue_free()
			break
	var zombie = Combat.melee_target(self,swing_heading,reach,"entity_minion")
	if zombie and zombie.health.current>0:
		zombie.health.damage(profile.get_meta("tag_damage"),true)
		if zombie.health.current == 0:
			condition.haste_left += float(profile.get_meta("zombie_haste"))


func _physics_process(delta):
	flourish_left = maxf(0,flourish_left-delta)
	if condition.is_stunned(): flourish_left = 0
	super._physics_process(delta)
	portals = portals.filter(func(p): return is_instance_valid(p) and not p.is_queued_for_deletion())
	var entered: Node3D
	for portal in portals:
		if position.distance_to(portal.position)<=PORTAL_RADIUS:
			entered = portal
			break
	if entered and not inside_portal and not condition.is_stunned():
		var destinations := portals.duplicate()
		destinations.erase(entered)
		destinations.shuffle()
		for dest in destinations:
			if teleport_to(dest):
				break
	inside_portal = entered != null
	if local_input:
		controls.show_portals(live_portal_count())

func live_portal_count() -> int:
	var count := 0
	for portal in portals:
		if is_instance_valid(portal) and not portal.is_queued_for_deletion():
			count += 1
	return count

func perform_skill(slot: int, forward: Vector3) -> bool:
	match slot:
		0:
			start_flourish(0,.19)
			return super.perform_skill(slot,forward)
		1:
			start_flourish(1,.36)
			var wave := InfectionWave.new()
			wave.hacklord = avatar.get_meta("hacklord",false)
			wave.profile = profile
			wave.position = position
			wave.heading = forward
			get_parent().add_child(wave)
		2:
			start_flourish(2,.28)
			cast_tether(forward)
		3:
			return cast_portal()
		4:
			if remains.is_empty():
				return false
			start_flourish(4,.83)
			var zombie := preload("res://gameplay/EntityMinion.gd").new()
			zombie.model.hacklord = avatar.get_meta("hacklord",false)
			zombie.profile = profile
			zombie.routes = routes
			zombie.position = remains.pop_front()
			get_parent().add_child(zombie)
		5:
			start_flourish(5,.75)
			for survivor in get_tree().get_nodes_in_group("survivor_target"):
				survivor.reveal(profile.get_meta("reveal_duration"))
		_:
			return super.perform_skill(slot,forward)
	return true

func cast_tether(forward: Vector3):
	var start := global_position
	var end := start+forward*preload("res://maps/NewGlassHouses.gd").SIZE.length()
	var best := INF
	var victim
	for target in get_tree().get_nodes_in_group("survivor_target"):
		var offset: Vector3 = target.global_position-start
		var along := offset.dot(forward)
		if along <= 0 or along >= best:
			continue
		if absf(offset.dot(forward.cross(Vector3.UP))) <= float(profile.get_meta("pull_radius"))+target.capsule.radius:
			best = along
			victim = target
	if victim:
		end = victim.global_position
		pull_to_clear_point(victim,start)
		victim.condition.slow_for(profile.get_meta("pull_survivor_slow"))
		victim.health.damage(profile.get_meta("pull_damage"),true)
	condition.slow_for(profile.get_meta("pull_killer_slow"))
	show_tether(start+Vector3.UP,end+Vector3.UP)
	get_tree().call_group("combat_debug","skill_box",start,forward,2*float(profile.get_meta("pull_radius")),(end-start).dot(forward),1.9)

# Phase through obstacles, then check the landing capsule so the survivor
# never finishes inside a wall. Back off towards the start if necessary.
func pull_to_clear_point(target, origin: Vector3):
	var from: Vector3 = target.global_position
	var desired := from.lerp(origin,float(profile.get_meta("pull_fraction")))
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = target.capsule
	query.exclude = [target.get_rid()]
	query.collision_mask = 3
	var space := get_world_3d().direct_space_state
	var steps := maxi(1,ceili(desired.distance_to(from)/.4))
	for i in steps:
		var point := desired.lerp(from,float(i)/steps)
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*2.4,point-Vector3.UP*4,1))
		if ground.is_empty() or ground.normal.y<.7 or ground.position.y>2.25:
			continue
		point.y = ground.position.y+.04
		query.transform = Transform3D(Basis.IDENTITY,point+target.collider.position)
		if space.intersect_shape(query,1).is_empty():
			target.global_position = point
			target.reset_physics_interpolation()
			return

func show_tether(start: Vector3, end: Vector3):
	if start.distance_to(end) < .05:
		return
	var kind := "hack_tether" if avatar.get_meta("hacklord",false) else "tether"
	var effect := Visuals.build(kind)
	get_parent().add_child(effect)
	effect.global_position = (start+end)*.5
	effect.look_at(end,Vector3.UP)
	effect.scale.z = start.distance_to(end)
	effect.add_to_group("network_effect")
	effect.set_meta("effect",kind)
	get_tree().create_timer(.22,false,true).timeout.connect(effect.queue_free)

func cast_portal() -> bool:
	portals = portals.filter(func(portal): return is_instance_valid(portal) and not portal.is_queued_for_deletion())
	if not is_on_floor():
		return false
	for existing in portals:
		if position.distance_to(existing.position) <= PORTAL_RADIUS*2:
			return false
	if portals.size() >= int(profile.get_meta("portal_count")):
		return false
	var portal := PhasePortal.new()
	portal.position = position
	portal.rotation.y = pivot.rotation.y
	inside_portal = true
	get_parent().add_child(portal)
	portals.append(portal)
	get_tree().call_group("combat_debug","skill_zone",portal,PORTAL_RADIUS,true)
	return true

func teleport_to(destination: Node3D) -> bool:
	var point := destination.global_position+Vector3.UP*.055
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY,point+Vector3.UP*capsule.height*.5)
	query.exclude = [get_rid()]
	query.collision_mask = 3
	if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
		return false
	global_position = point
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	return true
