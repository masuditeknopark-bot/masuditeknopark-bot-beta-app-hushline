extends "res://gameplay/KillerController.gd"

func damage_dash_contacts(start: Vector3):
	var hits := Combat.line_targets(self,start,global_position+dash_heading*.1,.65)
	if not hits.is_empty():
		hits[0].health.damage(30,true)
		dash_left = 0

func perform_skill(slot: int, forward: Vector3) -> bool:
	if slot < 2:
		return super.perform_skill(slot,forward)
	if slot == 3:
		for survivor in get_tree().get_nodes_in_group("survivor_target"):
			survivor.reveal(5.0)
		return true
	if slot != 2:
		return false
	var origin := global_position+Vector3.UP*.85
	var ray := PhysicsRayQueryParameters3D.create(origin,origin+forward*16,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var end: Vector3 = hit.get("position",ray.to)
	for target in Combat.line_targets(self,global_position,end-Vector3.UP*.85,.85):
		target.health.damage(15,true)
		target.condition.glitch.emit(2.0,.5)
	if DisplayServer.get_name() != "headless":
		var beam := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(.28,.28,maxf(.01,origin.distance_to(end)))
		var light := StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.albedo_color = Color("cd80ff")
		box.material = light
		beam.mesh = box
		add_child(beam)
		beam.top_level = true
		beam.global_position = (origin+end)*.5
		beam.look_at(beam.global_position+forward)
		var fade := beam.create_tween()
		fade.tween_property(beam,"scale",Vector3(.01,.01,1),.24)
		fade.tween_callback(beam.queue_free)
	return true

var release := 0.0
var release_pose := 0

func _physics_process(delta):
	var previous := casting
	super._physics_process(delta)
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
