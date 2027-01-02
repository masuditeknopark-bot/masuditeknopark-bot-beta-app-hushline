extends CharacterBody3D

const Combat := preload("res://systems/CombatSystem.gd")
var profile: Resource
var summoner: Node
var routes
var time_left: float
var pace: float
var target: Node3D
var path := PackedVector3Array()
const ArenaRoutes := preload("res://maps/ArenaRoutes.gd")
var refresh := 0.0
var recovery := preload("res://gameplay/RouteRecovery.gd").new()
var shell := preload("res://scripts/EffectVisuals.gd").build(&"courier")

var health := preload("res://systems/HealthSystem.gd").new()
var condition := preload("res://systems/FighterStatus.gd").new()
var spawn_left := 1.0

func _ready():
	health.maximum = 20
	health.current = 20
	health.depleted.connect(queue_free)
	add_child(health)
	add_child(condition)
	time_left = profile.get_meta("courier_lifetime")
	pace = profile.get_meta("courier_speed",4.5)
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
	get_tree().call_group("combat_debug","skill_zone",self,1.68,true)
	add_to_group("network_effect")
	set_meta("effect","courier")

func pick_route():
	var best := INF
	target = null
	path.clear()
	for survivor in get_tree().get_nodes_in_group("survivor_target"):
		if survivor.health.current == 0 or (survivor.condition.is_invisible() and survivor.reveal_left<=0):
			continue
		var distance := global_position.distance_squared_to(survivor.global_position)
		if is_instance_valid(summoner) and survivor == summoner.order_target:
			distance = -1
		if distance >= best:
			continue
		var end: Vector3 = survivor.global_position
		var candidate: PackedVector3Array = routes.route(global_position,end)
		if maxf(end.y,global_position.y)<.35 and absf(end.y-global_position.y)<.35 and Combat.clear_ray(get_world_3d(),global_position+Vector3.UP*.4,end+Vector3.UP*.4):
			candidate = PackedVector3Array([end])
		elif candidate.is_empty():
			continue
		target = survivor
		path = candidate
		best = distance

func _physics_process(delta: float):
	if spawn_left > 0:
		spawn_left -= delta
		if spawn_left <= 0:
			add_to_group("killer_target")
		return
	time_left -= delta
	if time_left <= 0:
		queue_free()
		return
	if condition.is_stunned(): return
	refresh -= delta
	if refresh <= 0 or not is_instance_valid(target) or target.health.current == 0 or (target.condition.is_invisible() and target.reveal_left<=0):
		pick_route()
		refresh = .28
	pace = 5.46 if target and global_position.distance_to(target.global_position) > 19.6 else 3.92
	if target and global_position.distance_to(target.global_position) <= 1.68:
		var capsule := Combat.target_capsule(target)
		if capsule and Combat.clear_ray(get_world_3d(),global_position+Vector3.UP*.4,capsule.global_position):
			var multiplier: int = summoner.damage_multiplier() if is_instance_valid(summoner) else 1
			target.health.damage(int(profile.get_meta("courier_damage"))*multiplier,true)
			target.health.ignite(profile.get_meta("burn_duration"),int(profile.get_meta("burn_damage"))*multiplier)
			target.condition.slow_for(3,.8)
			target.reveal(7.5)
			queue_free()
			return
	var direction := recovery.steer(self,ArenaRoutes.heading(path,global_position),path,delta)
	velocity.x = direction.x*pace
	velocity.z = direction.z*pace
	velocity.y -= 22*delta
	move_and_slide()
	if not direction.is_zero_approx():
		rotation.y = atan2(direction.x,direction.z)
