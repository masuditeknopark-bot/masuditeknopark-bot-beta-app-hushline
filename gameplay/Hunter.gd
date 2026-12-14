extends CharacterBody3D

const PROFILE := preload("res://characters/killers/bara.tres")
const Combat := preload("res://systems/CombatSystem.gd")
const ArenaRoutes := preload("res://maps/ArenaRoutes.gd")
const PACE := 5.35
const WINDUP := .34
const STRIKE_DISTANCE := 2.0

var survivor: CharacterBody3D
var routes: RefCounted
var avatar: Node3D
var path := PackedVector3Array()
var target: Node3D
var refresh_left := 0.0
var ready_in := 0.0
var windup_left := 0.0
var strike_target: Node3D
var strike_heading := Vector3.FORWARD

func _ready():
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = .35
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.9
	capsule.radius = .38
	var collider := CollisionShape3D.new()
	collider.position.y = .95
	collider.shape = capsule
	add_child(collider)
	avatar = load(PROFILE.get_meta("model")).new()
	add_child(avatar)
	avatar.dress(PROFILE)

func choose_target() -> Node3D:
	var best := 12.0
	var chosen: Node3D = null if survivor.condition.is_invisible() else survivor
	for decoy in get_tree().get_nodes_in_group("survivor_decoy"):
		var distance := global_position.distance_to(decoy.global_position)
		if distance < best and Combat.clear_path(get_world_3d(),global_position,decoy.global_position):
			best = distance
			chosen = decoy
	return chosen

func in_reach(subject: Node3D) -> bool:
	return is_instance_valid(subject) and not (subject == survivor and survivor.condition.is_invisible()) \
		and global_position.distance_to(subject.global_position) <= STRIKE_DISTANCE \
		and Combat.clear_path(get_world_3d(),global_position,subject.global_position)

func strike():
	if not in_reach(strike_target):
		return
	if strike_target == survivor:
		survivor.health.damage(PROFILE.get_meta("tag_damage"))
	else:
		strike_target.queue_free()

func _physics_process(delta: float):
	ready_in = maxf(0,ready_in-delta)
	var movement := Vector3.ZERO
	if windup_left > 0:
		windup_left = maxf(0,windup_left-delta)
		if windup_left == 0:
			strike()
	else:
		refresh_left -= delta
		if refresh_left <= 0 or not is_instance_valid(target):
			target = choose_target()
			if is_instance_valid(target):
				path = routes.route(global_position,target.global_position)
			refresh_left = .18
		if in_reach(target):
			strike_heading = global_position.direction_to(target.global_position)
			avatar.rotation.y = atan2(strike_heading.x,strike_heading.z)
			if ready_in <= 0:
				strike_target = target
				windup_left = WINDUP
				ready_in = 1.14
		else:
			movement = ArenaRoutes.heading(path,global_position)
			if not movement.is_zero_approx():
				avatar.rotation.y = atan2(movement.x,movement.z)
	velocity.x = movement.x*PACE
	velocity.z = movement.z*PACE
	velocity.y -= 22*delta
	move_and_slide()
	avatar.animate(Vector2(velocity.x,velocity.z).length(),delta)
	avatar.pose_attack(1.0-windup_left/WINDUP)
