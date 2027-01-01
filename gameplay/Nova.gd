extends Node3D

const Combat := preload("res://systems/CombatSystem.gd")
const RANGE := 16.0
const CONTACT_RADIUS := .85 * 1.5
const BLAST_RADIUS := 26.0 * .28 # Roblox studs to meters.
const SMALL_RADIUS := CONTACT_RADIUS # Floor impacts and expiry retain the old radius.
const SPEED := 32.0
const PULL_TIME := .22

var direction: Vector3
var remaining := RANGE
var pull_left := 0.0
var victims: Array[CharacterBody3D] = []
var orb: MeshInstance3D

func launch(origin: Vector3, aim: Vector3):
	top_level = true
	global_position = origin
	direction = origin.direction_to(aim)
	if DisplayServer.get_name() == "headless": return
	orb = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = .23
	sphere.height = .46
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("eeadff")
	sphere.material = glow
	orb.mesh = sphere
	add_child(orb)

func _physics_process(delta: float):
	if pull_left > 0:
		pull(delta)
		return
	var step := minf(remaining,SPEED*delta)
	var ray := PhysicsRayQueryParameters3D.create(global_position,global_position+direction*step,1)
	var wall := get_world_3d().direct_space_state.intersect_ray(ray)
	global_position = wall.get("position",ray.to)
	remaining -= step
	var radius := SMALL_RADIUS
	if not wall.is_empty():
		global_position += wall.normal * .01
		if wall.normal.y < .7:
			radius = BLAST_RADIUS
	elif not targets_in_radius(CONTACT_RADIUS).is_empty():
		radius = BLAST_RADIUS
	elif remaining > .00001:
		return
	detonate(radius)

func targets_in_radius(radius: float) -> Array[CharacterBody3D]:
	var hits: Array[CharacterBody3D] = []
	for target in get_tree().get_nodes_in_group("survivor_target"):
		if target.health.current <= 0 or target.health.invulnerable_left > 0: continue
		var collider := Combat.target_capsule(target)
		if not collider: continue
		var body: CapsuleShape3D = collider.shape
		var point := collider.global_position
		var half_axis := maxf(0,body.height*.5-body.radius)
		point.y += clampf(global_position.y-point.y,-half_axis,half_axis)
		if point.distance_to(global_position) > radius+body.radius: continue
		if not Combat.clear_ray(get_world_3d(),global_position,point): continue
		hits.append(target)
	return hits

func detonate(radius: float):
	victims = targets_in_radius(radius)
	for target in victims:
		target.health.damage(15,true)
		target.condition.glitch.emit(2.0,.5)
	pull_left = PULL_TIME
	if orb:
		var material: StandardMaterial3D = orb.mesh.material
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color("c675ff",.38)
		orb.scale = Vector3.ONE * (radius / orb.mesh.radius)
		var tween := create_tween().set_parallel()
		tween.tween_property(orb,"scale",Vector3.ONE*.05,PULL_TIME)
		tween.tween_property(material,"albedo_color:a",0.0,PULL_TIME)

func pull(delta: float):
	for target in victims:
		if not is_instance_valid(target) or target.health.current <= 0: continue
		var offset := (global_position-target.global_position).slide(Vector3.UP)
		var step := offset * minf(1,delta/pull_left)
		target.move_and_collide(step.limit_length((BLAST_RADIUS+0.5)*delta/PULL_TIME))
	pull_left -= delta
	if pull_left <= 0: queue_free()
