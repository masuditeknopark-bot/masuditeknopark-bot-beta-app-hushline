extends "res://gameplay/KillerController.gd"

const InfectionWave := preload("res://gameplay/InfectionWave.gd")
const PhasePortal := preload("res://gameplay/PhasePortal.gd")
const Visuals := preload("res://scripts/EffectVisuals.gd")
const PORTAL_RADIUS := 1.4
var portals: Array[Node3D] = []

func _physics_process(delta):
	super._physics_process(delta)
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
		1:
			var wave := InfectionWave.new()
			wave.profile = profile
			wave.position = position
			wave.heading = forward
			get_parent().add_child(wave)
		2:
			cast_tether(forward)
		3:
			return cast_portal()
		_:
			return super.perform_skill(slot,forward)
	return true

func cast_tether(forward: Vector3):
	var start := global_position
	var reach: float = profile.get_meta("pull_range")
	var end := start+forward*reach
	var wall := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(start+Vector3.UP,end+Vector3.UP,1))
	if not wall.is_empty():
		end = wall.position-Vector3.UP
	var hits := Combat.line_targets(self,start,end,profile.get_meta("pull_radius"))
	for target in hits:
		var pull := start-target.global_position
		if pull.dot(forward) >= 0:
			continue
		end = target.global_position
		pull.y = 0
		target.move_and_collide(pull*float(profile.get_meta("pull_fraction")))
		target.condition.slow_for(profile.get_meta("pull_survivor_slow"))
		target.health.damage(profile.get_meta("pull_damage"))
		break
	condition.slow_for(profile.get_meta("pull_killer_slow"))
	show_tether(start+Vector3.UP,end+Vector3.UP)

func show_tether(start: Vector3, end: Vector3):
	if start.distance_to(end) < .05:
		return
	var effect := Visuals.build(&"tether")
	get_parent().add_child(effect)
	effect.global_position = (start+end)*.5
	effect.look_at(end,Vector3.UP)
	effect.scale.z = start.distance_to(end)
	effect.add_to_group("network_effect")
	effect.set_meta("effect","tether")
	get_tree().create_timer(.22,false,true).timeout.connect(effect.queue_free)

func cast_portal() -> bool:
	portals = portals.filter(func(portal): return is_instance_valid(portal) and not portal.is_queued_for_deletion())
	if not is_on_floor():
		return false
	for index in portals.size():
		if global_position.distance_to(portals[index].global_position) <= PORTAL_RADIUS:
			if portals.size() < 2:
				return false
			return teleport_to(portals[(index+1)%portals.size()])
	if portals.size() >= int(profile.get_meta("portal_count")):
		return false
	var portal := PhasePortal.new()
	portal.position = position
	portal.rotation.y = pivot.rotation.y
	portal.lifetime = profile.get_meta("portal_duration")
	get_parent().add_child(portal)
	portals.append(portal)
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
