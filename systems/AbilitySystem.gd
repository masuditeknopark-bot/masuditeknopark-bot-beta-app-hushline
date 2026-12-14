extends Node

var remaining := 0.0
var ghost_remaining := 0.0
var dash_left := 0.0
var heading := Vector3.ZERO
var decoy: Node3D
var lifetime := 0.0

func activate(actor, direction: Vector3):
	if remaining > 0 or not actor.is_on_floor():
		return
	var data: Resource = actor.profile
	heading = direction.normalized()
	if heading.is_zero_approx():
		heading = Vector3.FORWARD.rotated(Vector3.UP,actor.pivot.rotation.y)
	remaining = data.get_meta("cooldown")
	dash_left = data.get_meta("dash_duration")
	lifetime = data.get_meta("decoy_duration")
	decoy = load(data.get_meta("model")).new()
	actor.get_parent().add_child(decoy)
	decoy.dress(data)
	decoy.add_to_group("survivor_decoy")
	decoy.add_to_group("network_effect")
	decoy.set_meta("effect","decoy")
	decoy.global_transform = actor.avatar.global_transform

func activate_ghost(actor):
	if ghost_remaining > .00001:
		return
	ghost_remaining = actor.profile.get_meta("ghost_cooldown")
	actor.condition.invisible_left = actor.profile.get_meta("ghost_duration")
	actor.avatar.hide()

func step(delta: float):
	ghost_remaining = maxf(0,ghost_remaining-delta)
	remaining = maxf(0,remaining-delta)
	dash_left = maxf(0,dash_left-delta)
	if is_instance_valid(decoy):
		lifetime -= delta
		if lifetime <= 0:
			decoy.queue_free()
			decoy = null
