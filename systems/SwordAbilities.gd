extends "res://systems/AbilitySystem.gd"

const Combat := preload("res://systems/CombatSystem.gd")
const Effects := preload("res://scripts/SurvivorEffects.gd")
const PRAY_RESULTS := ["Heal","Protection","Speed","Ice Strike","Highlight","Weakness","Slowness","Bleeding"]
const PRAY_ROLLS := 1_000_000
var ice_left := 0.0
var swing_slot := -1
var rng := RandomNumberGenerator.new()

func step(actor, delta: float):
	ice_left = maxf(0.0,ice_left-delta)
	super.step(actor,delta)

func attack_pose() -> float:
	# Soldier has separate animation bands for aiming and praying.
	var slot := casting if casting >= 0 else swing_slot
	if slot in [2,3] and (casting >= 0 or swing_left > 0):
		var windup: float = get_parent().profile.get_meta("windups")[slot]
		var time_left := windup_left+SWING_DURATION if casting >= 0 else swing_left
		return (2.0 if slot == 2 else 4.0)+1.0-time_left/(windup+SWING_DURATION)
	return 1.0-swing_left/SWING_DURATION

func perform(actor, slot: int, forward: Vector3):
	swing_left = SWING_DURATION
	swing_slot = slot
	var data: Resource = actor.profile
	var bonus := 1.0 if ice_left > .00001 else 0.0
	match slot:
		0,1:
			var killer = Combat.melee_target(actor,forward,data.get_meta("melee_range"),"killer_target")
			if slot == 0:
				if killer:
					if killer.condition.stun(float(data.get_meta("stab_stun"))+bonus):
						killer.condition.slow_after_stun(data.get_meta("stab_slow"),.1)
				else:
					actor.condition.slow_for(data.get_meta("miss_slow"),.5)
			elif killer and killer.condition.stun(float(data.get_meta("behead_stun"))+bonus):
				killer.condition.blind(data.get_meta("behead_blind"))
		2:
			shot(actor,forward,bonus)
		3:
			# The lethal result is one discrete roll out of one million.
			var result: String = "Death" if rng.randi_range(1,PRAY_ROLLS) == 1 else PRAY_RESULTS[rng.randi_range(0,PRAY_RESULTS.size()-1)]
			apply_prayer(actor,result)

func shot(actor, forward: Vector3, bonus: float):
	var origin: Vector3 = actor.global_position
	# Test as far as the furthest live target. No gameplay range cap.
	var reach := 10.0
	for killer in actor.get_tree().get_nodes_in_group("killer_target"):
		reach = maxf(reach,origin.distance_to(killer.global_position)+1.0)
	var end := origin + forward*reach
	var hits := Combat.line_targets(actor,origin,end,.12,"killer_target")
	if not hits.is_empty():
		var target := hits[0]
		end = target.global_position
		var distance := origin.distance_to(end)
		var tiers: PackedFloat32Array = actor.profile.get_meta("shot_stun")
		var tier := 0 if distance <= 5.0 else (1 if distance <= 10.0 else 2)
		target.condition.stun(tiers[tier]+bonus)
	var start := origin + Vector3.UP*.85
	end += Vector3.UP*.85
	if hits.is_empty():
		var query := PhysicsRayQueryParameters3D.create(start,end,1)
		var wall: Dictionary = actor.get_world_3d().direct_space_state.intersect_ray(query)
		if not wall.is_empty():
			end = wall.position
	if start.distance_to(end) > .05:
		var tracer := Effects.spawn(actor,&"shot",.18)
		tracer.global_position = (start+end)*.5
		tracer.look_at(end,Vector3.UP)
		tracer.scale.z = start.distance_to(end)

func apply_prayer(actor, result: String):
	var duration: float = actor.profile.get_meta("pray_duration")
	status_text = result
	status_left = duration
	match result:
		"Heal":
			actor.health.heal(30)
			status_left = 3.0
		"Protection":
			actor.health.protection_left = duration
		"Speed":
			actor.condition.haste_left = duration
		"Ice Strike":
			ice_left = duration
		"Highlight":
			actor.reveal(duration)
		"Weakness":
			actor.health.weakness_left = duration
		"Slowness":
			actor.condition.slow_for(duration,.5)
		"Bleeding":
			actor.health.bleed(int(duration))
		"Death":
			actor.health.kill()
