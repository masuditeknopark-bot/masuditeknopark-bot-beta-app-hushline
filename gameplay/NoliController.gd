extends "res://gameplay/KillerController.gd"

const Station := preload("res://gameplay/GeneratorStation.gd")
const RUSH_DAMAGE := 30
const Nova := preload("res://gameplay/Nova.gd")
const MIN_TELEPORT_DISTANCE := 5.0
var redirect_left := 0.0
var stations: Array[Station] = []
var destination: Station
var markers: Array[Label3D] = []

func _ready():
	super._ready()
	var objectives = get_parent().get("objectives")
	if not objectives: return
	for machine in objectives.machines:
		if machine.fake: continue
		stations.append(machine)
		if not local_input or DisplayServer.get_name() == "headless": continue
		var marker := Label3D.new()
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.no_depth_test = true
		marker.fixed_size = true
		marker.pixel_size = .001
		marker.font_size = 28
		marker.offset.y = 76
		marker.outline_size = 8
		add_child(marker)
		marker.top_level = true
		marker.global_position = machine.global_position + Vector3.UP * 2.6
		markers.append(marker)

func aimed_station(forward: Vector3) -> Station:
	var best := .8
	var target: Station
	for machine in stations:
		var offset := (machine.global_position - global_position).slide(Vector3.UP)
		if offset.length() < MIN_TELEPORT_DISTANCE: continue
		var score := forward.dot(offset.normalized())
		if score > best:
			best = score
			target = machine
	return target

func update_markers():
	if markers.is_empty(): return
	var ready_now := timers[3] <= 0 and not condition.is_stunned() and casting < 0 and dash_left <= 0
	var aim := aimed_station(Vector3.FORWARD.rotated(Vector3.UP,pivot.rotation.y)) if ready_now else destination
	for i in markers.size():
		var label := markers[i]
		var selected := stations[i] == aim
		label.visible = (ready_now and global_position.distance_to(stations[i].global_position) >= MIN_TELEPORT_DISTANCE) or (casting == 3 and selected)
		if not label.visible: continue
		label.modulate = Color("ffda65") if selected else Color("d69bff")
		label.text = "> GEN <" if selected else "GEN"

func cast_skill(slot: int):
	if slot == 3 and not stations.is_empty():
		if casting >= 0 or timers[3] > 0 or dash_left > 0 or condition.is_stunned(): return
		destination = aimed_station(Vector3.FORWARD.rotated(Vector3.UP,pivot.rotation.y))
		if not destination: return
	super.cast_skill(slot)

func teleport_to(machine: Station) -> bool:
	# Check the full character capsule so a wall or another player cannot trap Noli.
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.exclude = [get_rid()]
	query.collision_mask = collision_mask
	for side in [Vector3.BACK,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD]:
		var landing: Vector3 = machine.global_position + side * 1.55 + Vector3.UP * .05
		query.transform = Transform3D(Basis.IDENTITY,landing + collider.position)
		if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): continue
		global_position = landing
		velocity = Vector3.ZERO
		reset_physics_interpolation()
		return true
	return false

func resolve_motion(direction: Vector3, speed: float, delta: float) -> Vector3:
	if dash_left > 0:
		var facing := Vector3.FORWARD.rotated(Vector3.UP,pivot.rotation.y)
		var turn := dash_heading.signed_angle_to(facing,Vector3.UP)
		var limit := deg_to_rad(150.0 if dash_left > 6.5 else 85.0) * delta
		dash_heading = dash_heading.rotated(Vector3.UP,clampf(turn,-limit,limit)).normalized()
	var motion := super.resolve_motion(direction,speed,delta)
	if dash_moved and redirect_left > 0:
		redirect_left = maxf(0,redirect_left-delta)
		dash_heading = Vector3.FORWARD.rotated(Vector3.UP,pivot.rotation.y)
		dash_moved = false
		return Vector3.ZERO
	return motion

func damage_dash_contacts(start: Vector3):
	var hits := Combat.line_targets(self,start,global_position+dash_heading*.1,.65)
	# A second hit requires leaving the sweep and entering it again.
	for target in dash_victims:
		if target not in hits:
			dash_victims[target] = false
	for target in hits:
		if dash_victims.get(target,false) or target.health.invulnerable_left > 0:
			continue
		var slam := dash_victims.has(target)
		dash_victims[target] = true
		target.health.damage(RUSH_DAMAGE * (3 if slam else 1),true)
		if slam:
			dash_left = 0
		else:
			redirect_left = .32
		break

func perform_skill(slot: int, forward: Vector3) -> bool:
	if slot < 2:
		return super.perform_skill(slot,forward)
	if slot == 3:
		if not stations.is_empty():
			var target := destination if destination else aimed_station(forward)
			destination = null
			if not target or global_position.distance_to(target.global_position) < MIN_TELEPORT_DISTANCE or not teleport_to(target):
				timers[3] = 0
				return false
		for survivor in get_tree().get_nodes_in_group("survivor_target"):
			survivor.reveal(5.0)
		return true
	if slot != 2:
		return false
	# Sample the center of the view at release, including shift lock and pitch.
	var origin := global_position + Vector3.UP*.85
	var eye := camera.global_position if camera else pivot.global_position
	var aim := -camera.global_basis.z if camera else -pivot.global_basis.z
	var ray := PhysicsRayQueryParameters3D.create(eye,eye+aim*(Nova.RANGE+eye.distance_to(origin)),3,[get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var point: Vector3 = hit.get("position",ray.to)
	if (point-origin).dot(aim) <= 0: point = ray.to
	var nova := Nova.new()
	add_child(nova)
	nova.launch(origin,point)
	return true

var release := 0.0
var release_pose := 0

func _physics_process(delta):
	var previous := casting
	super._physics_process(delta)
	if dash_left <= .00001:
		redirect_left = 0
		dash_victims.clear()
	if casting != 3: destination = null
	update_markers()
	if condition.is_stunned():
		release = 0
		return
	if casting > 0:
		avatar.pose_skill(casting,smoothstep(0.,1.,1.-windup_left/windups[casting]))
	elif dash_moved:
		avatar.pose_skill(4,1.)
		release_pose = 4
		release = .24
	elif casting < 0 and swing_left <= 0.:
		if previous in [2,3]:
			release_pose = 5 if previous == 2 else 3
			release = .38 if previous == 2 else 1.25
		if release > 0.:
			avatar.pose_skill(release_pose,smoothstep(0.,.26,release))
			release -= delta
	else:
		release = 0
