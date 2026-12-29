extends CharacterBody3D

const Combat := preload("res://systems/CombatSystem.gd")
const Routes := preload("res://maps/ArenaRoutes.gd")
var health := preload("res://systems/HealthSystem.gd").new()
var recovery := preload("res://gameplay/RouteRecovery.gd").new()
var model := preload("res://characters/Zombie.gd").new()
var routes
var profile: Resource
var target: Node3D
var path := PackedVector3Array()
var refresh := 0.0
var attack_left := 0.0

func _ready():
	get_tree().call_group("combat_debug","skill_zone",self,1.45,true)
	add_to_group("network_effect")
	add_to_group("entity_minion")
	set_meta("effect","hack_zombie" if model.hacklord else "zombie")
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = .35
	var collider := CollisionShape3D.new()
	var body := CapsuleShape3D.new()
	body.height = 1.9
	body.radius = .35
	collider.shape = body
	collider.position.y = .95
	add_child(collider)
	add_child(model)
	add_child(health)
	health.maximum = profile.get_meta("zombie_hp")
	health.current = health.maximum
	model.set_hp(health.current)
	health.changed.connect(func(): model.set_hp(health.current))
	health.depleted.connect(queue_free)

func seek():
	path.clear()
	target = null
	var best: float = profile.get_meta("zombie_radius")
	for actor in get_tree().get_nodes_in_group("survivor_target"):
		var gap := global_position.distance_to(actor.global_position)
		if gap <= best and not actor.condition.is_invisible():
			best = gap
			target = actor
	if target:
		path = routes.route(global_position,target.global_position)

func _physics_process(delta: float):
	refresh -= delta
	attack_left -= delta
	if refresh <= 0:
		seek()
		refresh = .2
	var dir := Vector3.ZERO
	if is_instance_valid(target) and target.alive and not target.condition.is_invisible():
		var gap := global_position.distance_to(target.global_position)
		if gap < 1.45 and Combat.clear_path(get_world_3d(),global_position,target.global_position):
			if attack_left <= .00001:
				target.health.damage(profile.get_meta("zombie_damage"),true)
				attack_left = 1.0
		elif gap <= float(profile.get_meta("zombie_radius")):
			dir = recovery.steer(self,Routes.heading(path,global_position),path,delta)
	if not dir.is_zero_approx():
		rotation.y = atan2(dir.x,dir.z)
	velocity.x = dir.x*4.6
	velocity.z = dir.z*4.6
	velocity.y -= delta*22
	move_and_slide()
	model.animate(dir.length()*4.6,delta)
