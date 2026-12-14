extends CharacterBody3D

const Combat := preload("res://systems/CombatSystem.gd")
var profile: Resource
var routes
var time_left: float
var pace := 4.5
var target: Node3D
var path := PackedVector3Array()
const ArenaRoutes := preload("res://maps/ArenaRoutes.gd")
var refresh := 0.0
var shell := preload("res://scripts/Set.gd").new()

func _ready():
	time_left = profile.get_meta("courier_lifetime")
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = .25
	var capsule := CapsuleShape3D.new()
	capsule.radius = .26
	capsule.height = .8
	var collider := CollisionShape3D.new()
	collider.position.y = .4
	collider.shape = capsule
	add_child(collider)
	add_child(shell)
	shell.block(Vector3(0,.39,0),Vector3(.48,.3,.54),"333747",false)
	shell.block(Vector3(0,.56,0),Vector3(.36,.1,.42),"cf6e33",false)
	shell.block(Vector3(0,.45,.29),Vector3(.26,.054,.03),"ffb348",false,true)
	for side in [-1,1]:
		shell.block(Vector3(side*.21,.16,0),Vector3(.14,.24,.48),"151925",false)

func pick_route():
	var best := INF
	target = null
	path.clear()
	for survivor in get_tree().get_nodes_in_group("survivor_target"):
		var distance := global_position.distance_squared_to(survivor.global_position)
		if distance >= best:
			continue
		var candidate: PackedVector3Array = routes.route(global_position,survivor.global_position)
		if candidate.is_empty():
			continue
		target = survivor
		path = candidate
		best = distance

func _physics_process(delta: float):
	time_left -= delta
	if time_left <= 0:
		queue_free()
		return
	refresh -= delta
	if refresh <= 0 or not is_instance_valid(target) or target.health.current == 0:
		pick_route()
		refresh = .28
	if target and global_position.distance_to(target.global_position) <= 1.12:
		if Combat.clear_path(get_world_3d(),global_position,target.global_position):
			target.health.damage(profile.get_meta("courier_damage"))
			target.health.ignite(profile.get_meta("burn_duration"),profile.get_meta("burn_damage"))
			queue_free()
			return
	var direction := ArenaRoutes.heading(path,global_position)
	velocity.x = direction.x*pace
	velocity.z = direction.z*pace
	velocity.y -= 22*delta
	move_and_slide()
	if not direction.is_zero_approx():
		shell.rotation.y = atan2(direction.x,direction.z)
