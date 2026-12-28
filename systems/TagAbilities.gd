extends "res://systems/AbilitySystem.gd"

var tags := []
var healing := []
var ticks := 0
var next_tick := 0.0
var action_left := 0.0

func tagged_allies() -> Array:
	tags = tags.filter(func(a): return is_instance_valid(a) and a.alive and a.health.current>0)
	return tags

func inside(center, target, width: float) -> bool:
	var d: Vector3 = (target.global_position-center.global_position).abs()
	return maxf(d.x,d.z)<=width*.5 and d.y<2

func nearest(actor):
	if tagged_allies().size()>=data_for(actor).get_meta("tag_limit"):
		return null
	var best
	var distance := INF
	for ally in get_tree().get_nodes_in_group("survivor_target"):
		if ally==actor or ally in tags or not ally.alive or ally.get_parent()!=actor.get_parent():
			continue
		if inside(actor,ally,data_for(actor).get_meta("tag_width")):
			var gap: float = actor.global_position.distance_squared_to(ally.global_position)
			if gap<distance:
				best = ally
				distance = gap
	return best

func request(actor,slot: int):
	if slot==0 and not nearest(actor):
		return
	if slot!=0 and tagged_allies().is_empty():
		return
	super.request(actor,slot)

func step(actor,delta: float):
	super.step(actor,delta)
	action_left = maxf(0,action_left-delta)
	status_text = "TAG  %d / %d" % [tagged_allies().size(),data_for(actor).get_meta("tag_limit")]
	next_tick -= delta
	while ticks>0 and next_tick<=.00001:
		ticks -= 1
		next_tick += 1
		for ally in healing:
			if is_instance_valid(ally) and ally.alive:
				ally.health.heal(data_for(actor).get_meta("heal_amount"))

func attack_pose() -> float:
	return 4.0+1.0-action_left/.65 if action_left>0 else 1.0

func perform(actor,slot: int,_forward: Vector3):
	action_left = .65
	var allies := tagged_allies()
	match slot:
		0:
			var ally = nearest(actor)
			get_tree().call_group("combat_debug","skill_square",actor.global_position,data_for(actor).get_meta("tag_width"))
			if ally:
				tags.append(ally)
		1:
			var occupied := []
			for ally in allies:
				summon(actor,ally,occupied)
		2:
			var width: float = data_for(actor).get_meta("shock_width")
			var hit := {}
			for center in allies:
				get_tree().call_group("combat_debug","skill_square",center.global_position,width)
				var wave := preload("res://scripts/SurvivorEffects.gd").spawn(actor,&"shockwave",.4)
				wave.global_position = center.global_position
				wave.scale = Vector3(width,1,width)
				for killer in get_tree().get_nodes_in_group("killer_target"):
					if killer in hit or not inside(center,killer,width):
						continue
					hit[killer] = true
					killer.condition.stun(2.0)
					killer.condition.flash_left = 1.0
				for survivor in get_tree().get_nodes_in_group("survivor_target"):
					if inside(center,survivor,width):
						survivor.condition.flash_left = 1.0
		3:
			healing = allies.duplicate()
			ticks = data_for(actor).get_meta("heal_ticks")
			next_tick = 1.0

func summon(actor,ally,occupied: Array):
	var space: PhysicsDirectSpaceState3D = actor.get_world_3d().direct_space_state
	for i in 8:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,i*PI/4)*1.4
		var start: Vector3 = actor.global_position+Vector3.UP*.95
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start+offset,start+offset-Vector3.UP*1.6,1))
		if floor_hit.is_empty() or floor_hit.normal.y<.75 or i in occupied:
			continue
		if actor.test_move(actor.global_transform.translated(Vector3.UP*.05),offset):
			continue
		var landing: Vector3 = floor_hit.position+Vector3.UP*.03
		if ally.test_move(Transform3D(ally.global_basis,landing),Vector3.DOWN*.01):
			continue
		occupied.append(i)
		ally.global_position = landing
		ally.velocity = Vector3.ZERO
		ally.reset_physics_interpolation()
		return

func support_action(actor,threat) -> int:
	for ally in tagged_allies():
		if timers[2]<=0 and inside(ally,threat,data_for(actor).get_meta("shock_width")):
			return 2
		if timers[3]<=0 and ally.health.current<ally.health.maximum:
			return 3
		if timers[1]<=0 and ally.position.distance_to(threat.position)<5 and actor.position.distance_to(threat.position)>12:
			return 1
	return 0 if nearest(actor) else -1
