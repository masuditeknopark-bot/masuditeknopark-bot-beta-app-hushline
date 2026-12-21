extends "res://systems/AbilitySystem.gd"

const Clone := preload("res://gameplay/Clone.gd")

var trick_left := 0.0

func step(actor, delta: float):
	trick_left = maxf(0,trick_left-delta)
	super.step(actor,delta)

func perform(actor, slot: int, forward: Vector3):
	match slot:
		0:
			trick_left = data_for(actor).get_meta("decoy_duration")
			for side in [-1,1]:
				var copy := Clone.new()
				copy.profile = data_for(actor)
				copy.heading = forward.rotated(Vector3.UP,side*.82)
				copy.position = actor.position
				actor.get_parent().add_child(copy)
		1:
			actor.condition.invisible_left = data_for(actor).get_meta("ghost_duration")
		2:
			boost_left = data_for(actor).get_meta("cola_duration")
		3:
			hearing = not hearing
