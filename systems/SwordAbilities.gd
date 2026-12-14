extends "res://systems/AbilitySystem.gd"

const Combat := preload("res://systems/CombatSystem.gd")
var stabbing := false
var swing_left := 0.0
const SWING_SECONDS := .34
var rng := RandomNumberGenerator.new()

func activate(actor, _direction: Vector3):
	if remaining > .00001 or stabbing:
		return
	remaining = 20.0
	swing_left = SWING_SECONDS
	var forward := Vector3.FORWARD.rotated(Vector3.UP,actor.pivot.rotation.y)
	var killer = Combat.melee_target(actor,forward,2.75,"killer_target")
	if killer:
		killer.condition.stun(5.7)
		actor.health.heal(rng.randi_range(5,10))

func activate_ghost(actor):
	if ghost_remaining > .00001 or not actor.is_on_floor():
		return
	ghost_remaining = 20.1
	dash_left = .29
	stabbing = true
	swing_left = SWING_SECONDS
	heading = Vector3.FORWARD.rotated(Vector3.UP,actor.pivot.rotation.y)

func after_move(actor, start: Vector3):
	if not stabbing:
		return
	for killer in Combat.line_targets(actor,start,actor.global_position+heading*.09,.52,"killer_target"):
		killer.condition.stun(8.0)
		stabbing = false
		dash_left = 0
		return
	if dash_left <= .00001 or actor.is_on_wall():
		stabbing = false
		dash_left = 0
		actor.condition.slow_for(5.0,.5)

func cancel():
	super.cancel()
	stabbing = false

func cooldowns() -> PackedFloat32Array:
	return PackedFloat32Array([remaining,ghost_remaining])

func step(delta: float):
	super.step(delta)
	swing_left = maxf(0.0,swing_left-delta)

func attack_pose() -> float:
	return 1.0-swing_left/SWING_SECONDS
