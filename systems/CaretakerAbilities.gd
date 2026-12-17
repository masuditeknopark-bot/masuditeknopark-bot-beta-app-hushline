extends "res://systems/AbilitySystem.gd"

const Medicated := preload("res://gameplay/Medicated.gd")
const Effects := preload("res://scripts/SurvivorEffects.gd")
const Combat := preload("res://systems/CombatSystem.gd")

func attack_pose() -> float:
	return 1.0-swing_left/SWING_DURATION

func perform(actor, slot: int, forward: Vector3):
	var data: Resource = actor.profile
	match slot:
		0:
			swing_left = SWING_DURATION
			var flask := Medicated.new()
			flask.profile = data
			flask.forward = forward
			flask.position = actor.position
			actor.get_parent().add_child(flask)
		1:
			# Only the casting player's view consumes this timer.
			monitor_left = data.get_meta("monitor_duration")
		2:
			swing_left = SWING_DURATION
			var radius: float = data.get_meta("slice_radius")
			var ring := Effects.spawn(actor,&"slice",.36)
			ring.global_position = actor.global_position
			ring.scale = Vector3.ONE*radius
			for killer in get_tree().get_nodes_in_group("killer_target"):
				if actor.global_position.distance_to(killer.global_position) > radius:
					continue
				if Combat.clear_path(actor.get_world_3d(),actor.global_position,killer.global_position):
					if killer.condition.stun(data.get_meta("slice_stun")):
						killer.condition.blind(data.get_meta("slice_blind"))
