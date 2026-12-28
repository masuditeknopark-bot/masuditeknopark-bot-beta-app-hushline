extends CharacterBody3D

const Routes := preload("res://maps/ArenaRoutes.gd")

var profile: Resource
var heading: Vector3
var avatar
var health := preload("res://systems/HealthSystem.gd").new()
var stamina := preload("res://systems/Stamina.gd").new()
var bars := preload("res://UI/FighterBars.gd").new()
var lifetime := 0.0
var path := PackedVector3Array()
var next_route := 0.0

func _ready():
	lifetime = profile.get_meta("decoy_duration")
	add_to_group("survivor_decoy")
	add_to_group("network_effect")
	set_meta("effect","decoy")
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = .35
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .36
	capsule.height = 1.9
	collider.shape = capsule
	collider.position.y = .95
	add_child(collider)
	add_child(health)
	health.maximum = int(profile.get_meta("hp",100))
	health.current = health.maximum
	health.depleted.connect(queue_free)
	stamina.maximum = float(profile.get_meta("stamina",100))
	stamina.current = stamina.maximum
	add_child(bars)
	bars.set_values(health.current,health.maximum,stamina.current,stamina.maximum)
	avatar = load(profile.get_meta("model")).new()
	add_child(avatar)
	avatar.dress(profile)
	rotation.y = atan2(heading.x,heading.z)

func reroute():
	next_route = .9
	path.clear()
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		if is_on_wall():
			heading = heading.bounce(get_wall_normal()).normalized()
		return
	# Favor running straight, turning only when a route ends at a wall.
	for turn in [0.0, 1.25, -1.25, PI]:
		var goal := global_position + heading.rotated(Vector3.UP,turn)*9
		var candidate := Routes.find_path(map,global_position,goal)
		if candidate.size() > 1 and candidate[-1].distance_to(global_position) > 3:
			path = candidate
			break

func _physics_process(delta: float):
	lifetime -= delta
	if lifetime <= 0:
		queue_free()
		return
	next_route -= delta
	if next_route <= 0:
		reroute()
	var direction := Routes.heading(path,global_position)
	if not direction.is_zero_approx():
		heading = direction
	elif global_position.y > .35:
		next_route = 0
	var running := stamina.step(delta,true,false)
	var speed := float(profile.get_meta("run" if running else "walk"))
	bars.set_values(health.current,health.maximum,stamina.current,stamina.maximum)
	var travel := direction if global_position.y > .35 else heading
	velocity.x = travel.x * speed
	velocity.z = travel.z * speed
	velocity.y -= 22*delta
	move_and_slide()
	if is_on_wall() and next_route < .75:
		heading = heading.bounce(get_wall_normal()).normalized()
		next_route = 0
	rotation.y = atan2(heading.x,heading.z)
	avatar.animate(Vector2(velocity.x,velocity.z).length(),delta)
