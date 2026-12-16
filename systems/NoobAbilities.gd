extends "res://systems/AbilitySystem.gd"

const Clone := preload("res://gameplay/Clone.gd")

func perform(actor, slot: int, forward: Vector3):
	match slot:
		0:
			for side in [-1,1]:
				var copy := Clone.new()
				copy.profile = actor.profile
				copy.heading = forward.rotated(Vector3.UP,side*.82)
				copy.position = actor.position
				actor.get_parent().add_child(copy)
		1:
			actor.condition.invisible_left = actor.profile.get_meta("ghost_duration")
		2:
			boost_left = actor.profile.get_meta("cola_duration")
		3:
			hearing = not hearing
