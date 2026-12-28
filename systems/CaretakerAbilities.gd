extends "res://systems/AbilitySystem.gd"

const Medicated := preload("res://gameplay/Medicated.gd")
const Effects := preload("res://scripts/SurvivorEffects.gd")
const Combat := preload("res://systems/CombatSystem.gd")

# Separate ranges keep replica interpolation within a single action.
var released := -1

func attack_pose() -> float:
	if casting == 0 or casting == 2:
		var duration: float = get_parent().profile.get_meta("windups")[casting]
		return (4.0 if casting == 0 else 8.0) + (1.0-windup_left/duration)*.7
	if swing_left > 0:
		return (4.7 if released == 0 else 8.7) + .3*(1.0-swing_left/SWING_DURATION)
	if monitor_left > 0 and not get_parent().condition.is_stunned():
		return 6.0 + 1.0-monitor_left/get_parent().profile.get_meta("monitor_duration")
	return 1.0

func perform(actor, slot: int, forward: Vector3):
	var data: Resource = data_for(actor)
	released = slot
	swing_left = 0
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
			get_tree().call_group("combat_debug","skill_zone",actor,radius)
			var ring := Effects.spawn(actor,&"slice",.36)
			ring.global_position = actor.global_position
			ring.scale = Vector3.ONE*radius
			for killer in get_tree().get_nodes_in_group("killer_target"):
				if actor.global_position.distance_to(killer.global_position) > radius:
					continue
				if Combat.clear_path(actor.get_world_3d(),actor.global_position,killer.global_position):
					if killer.condition.stun(data.get_meta("slice_stun")):
						killer.condition.blind(data.get_meta("slice_blind"))
