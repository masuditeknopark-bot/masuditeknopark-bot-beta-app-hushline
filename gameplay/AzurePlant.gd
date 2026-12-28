extends Node3D

signal hit(killed: bool)

const Combat := preload("res://systems/CombatSystem.gd")
const Visuals := preload("res://scripts/EffectVisuals.gd")

const BULB_RADIUS := 12.0
const BULB_HEARING_RADIUS := 3.375
const VINE_RADIUS := 6.0

var vine := false
var arm_left := 1.2
var recovery := 0.0
var attack_left := 0.0
var victim: Node3D
var seen_left := 0.0
var shot_left := 0.0
var trapped: Node3D
var trap_left := 0.0

func _ready():
	var kind := &"azure_vine" if vine else &"azure_bulb"
	set_meta("effect",kind)
	add_to_group("network_effect")
	add_child(Visuals.build(kind))
	get_tree().call_group("combat_debug","skill_zone",self,VINE_RADIUS if vine else BULB_RADIUS,true)

func find_target(radius: float, hearing := false) -> Node3D:
	var best := radius
	var result: Node3D
	for actor in get_tree().get_nodes_in_group("survivor_target"):
		var distance := global_position.distance_to(actor.global_position)
		var audible: bool = hearing and distance <= BULB_HEARING_RADIUS and actor.velocity.length() >= 4.5
		if distance <= best and (audible or (not actor.condition.is_invisible() and Combat.clear_path(get_world_3d(),global_position,actor.global_position))):
			result = actor
			best = distance
	return result

func trigger() -> bool:
	if not vine or arm_left > 0 or recovery > 0 or attack_left > 0:
		return false
	victim = find_target(VINE_RADIUS)
	if not victim:
		return false
	attack_left = .6
	return true

func _physics_process(delta: float):
	if vine:
		step_vine(delta)
	else:
		step_bulb(delta)

func step_bulb(delta: float):
	var target := find_target(BULB_RADIUS,true)
	if target:
		victim = target
		seen_left = 1.5
	else:
		seen_left -= delta
	shot_left -= delta
	if seen_left <= 0 or shot_left > 0 or not is_instance_valid(victim) or not victim.alive or global_position.distance_squared_to(victim.global_position)>BULB_RADIUS*BULB_RADIUS:
		return
	shot_left = .45
	Visuals.azure_trace(self,global_position+Vector3.UP*.55,victim.global_position+Vector3.UP,&"azure_tether",.16)
	if Combat.clear_path(get_world_3d(),global_position,victim.global_position):
		victim.condition.add_atropa(1)
		damage_target(4)

func step_vine(delta: float):
	arm_left = maxf(0,arm_left-delta)
	recovery = maxf(0,recovery-delta)
	if is_instance_valid(trapped):
		trap_left -= delta
		if trap_left <= 0 or not trapped.alive:
			release()
		else:
			trapped.condition.slow_for(.06,0)
	if attack_left > 0:
		attack_left -= delta
		if attack_left <= 0:
			recovery = 6.5
			if is_instance_valid(victim) and victim.alive and global_position.distance_to(victim.global_position)<=VINE_RADIUS and Combat.clear_path(get_world_3d(),global_position,victim.global_position):
				victim.condition.add_atropa(3)
				damage_target(randi_range(10,14))
				if victim.alive:
					trapped = victim
					trap_left = 5.0
					trapped.health.damaged.connect(on_damage)
	else:
		trigger()

func damage_target(amount: int):
	var before: int = victim.health.current
	victim.health.damage(amount,true)
	if victim.health.current < before:
		hit.emit(victim.health.current == 0)

func on_damage(amount: int):
	if amount > 10 and is_instance_valid(trapped):
		trapped.condition.haste_left = maxf(1.0,trapped.condition.haste_left)
		release()

func release():
	if is_instance_valid(trapped):
		trapped.health.damaged.disconnect(on_damage)
	trapped = null
