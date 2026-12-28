extends "res://systems/AbilitySystem.gd"

const Visual := preload("res://characters/Deivy.gd")
var lamps := []
var torches := []
var spirit: Node3D
var torch_locked := false
var haste_left := 0.0
var aura_left := 0.0
var pulse := 0.0
var clock := 0.0
var copies := {}
var borrowed
var copied_slot := 0
var stab_moved := false
var trick_left := 0.0

func _ready():
	super._ready()
	get_parent().health.damaged.connect(lose_lamp)
	get_parent().health.depleted.connect(cleanup)

func _exit_tree():
	if get_parent() and get_parent().is_inside_tree():
		cleanup()

func cleanup():
	for item in lamps+torches:
		if is_instance_valid(item):
			item.queue_free()
	lamps.clear()
	torches.clear()
	if is_instance_valid(spirit):
		spirit.queue_free()
		spirit = null

func lose_lamp(_damage: int):
	if not lamps.is_empty():
		lamps.pop_back().queue_free()

func effect(actor,kind: StringName) -> Node3D:
	var item := Visual.prop(kind)
	actor.get_parent().add_child(item)
	item.set_meta("effect",String(kind))
	item.add_to_group("network_effect")
	return item

func nearest(actor,half: float,copying := false):
	var best
	var distance := INF
	for ally in get_tree().get_nodes_in_group("survivor_target"):
		if ally==actor or not ally.alive or ally.get_parent()!=actor.get_parent():
			continue
		if copying and ally.ability.get_script()==get_script():
			continue
		var d: Vector3 = (ally.global_position-actor.global_position).abs()
		if maxf(d.x,d.z)<=half and d.y<2 and d.length_squared()<distance:
			best = ally
			distance = d.length_squared()
	return best

func request(actor,slot: int):
	if spirit:
		if slot==3 and actor.alive and actor.health.current > 0:
			spirit.queue_free()
			spirit = null
			actor.pivot.position = Vector3.UP*1.56
			timers[slot] = actor.profile.get_meta("cooldowns")[slot]
		return
	if casting>=0 or slot<0 or slot>=4 or timers[slot]>.00001 or not actor.alive or actor.condition.is_stunned():
		return
	if slot==1:
		if not actor.is_on_floor():
			return
		for torch in torches:
			if actor.global_position.distance_to(torch.global_position-Vector3.UP*1.1)<2:
				return
	if slot!=2:
		super.request(actor,slot)
		return
	var ally = nearest(actor,5,true)
	get_tree().call_group("combat_debug","skill_square",actor.global_position,10.0)
	if not ally:
		status_text = "CLONED · Dekati survivor"
		status_left = 1
		return
	var profile: Resource = ally.profile
	if not copies.has(profile):
		var kit = load(profile.get_meta("ability")).new()
		kit.source_profile = profile
		actor.add_child(kit)
		copies[profile] = kit
	borrowed = copies[profile]
	copied_slot = maxi(0,ally.ability.last_slot)
	if borrowed.has_method("tagged_allies"):
		if copied_slot==0 and not borrowed.nearest(actor):
			return
		if copied_slot!=0 and borrowed.tagged_allies().is_empty():
			borrowed.tags.append(ally)
	casting = 2
	timers[2] = profile.get_meta("cooldowns")[copied_slot]
	windup_left = profile.get_meta("windups")[copied_slot]
	status_text = "CLONED · "+profile.get_meta("survivor_labels")[copied_slot]
	status_left = windup_left+2
	if windup_left<=0:
		release(actor)

func tagged_allies() -> Array:
	for kit in copies.values():
		if kit.has_method("tagged_allies"):
			return kit.tagged_allies()
	return []

func perform(actor,slot: int,forward: Vector3):
	swing_left = SWING_DURATION
	match slot:
		0:
			lamps.append(effect(actor,&"lantern" if lamps.size()%2==0 else &"violet_lantern"))
			aura_left = actor.profile.get_meta("lantern_duration")
			pulse = 0
			orbit(actor)
		1:
			if torches.size()==2:
				torches.pop_front().queue_free()
			var torch := effect(actor,&"lighttorch")
			torch.global_position = actor.global_position+Vector3.UP*1.1
			torches.append(torch)
			torch_locked = true
		2:
			borrowed.perform(actor,copied_slot,forward)
		3:
			# Keep the return action available until Deivy rejoins the body.
			timers[slot] = 0.0
			spirit = effect(actor,&"spirit")
			spirit.global_position = actor.global_position+Vector3.UP*1.5

func attack_pose() -> float:
	return 5.0-swing_left/SWING_DURATION if swing_left>0 else 1.0

func orbit(actor):
	for i in lamps.size():
		var angle := clock*.95+TAU*i/lamps.size()
		lamps[i].global_position = actor.global_position+Vector3(cos(angle)*.97,1.7+.14*sin(clock*3+i),sin(angle)*.97)
		lamps[i].rotation.z = sin(clock*2+i)*.15

func travel(actor):
	if torches.size()!=2 or spirit:
		return
	for i in 2:
		var base: Vector3 = torches[i].global_position-Vector3.UP*1.1
		if actor.global_position.distance_to(base)>.8:
			continue
		if torch_locked:
			return
		var dest: Vector3 = torches[1-i].global_position-Vector3.UP*1.04
		if actor.test_move(Transform3D(actor.global_basis,dest),Vector3.DOWN*.02):
			return
		actor.global_position = dest
		actor.velocity = Vector3.ZERO
		actor.reset_physics_interpolation()
		torch_locked = true
		haste_left = actor.profile.get_meta("torch_duration")
		return
	torch_locked = false

func step(actor,delta: float):
	super.step(actor,delta)
	clock += delta
	stab_moved = false
	hearing = false
	for kit in copies.values():
		kit.step(actor,delta)
		boost_left = maxf(boost_left,kit.boost_left)
		monitor_left = maxf(monitor_left,kit.monitor_left)
		hearing = hearing or kit.hearing
		stab_moved = stab_moved or kit.get("stab_moved")==true
		if kit.get("trick_left")!=null:
			trick_left = kit.trick_left
	if not actor.alive:
		return
	orbit(actor)
	travel(actor)
	accelerate(minf(delta,haste_left)*actor.profile.get_meta("torch_boost"))
	haste_left = maxf(0,haste_left-delta)
	if aura_left>0 and not lamps.is_empty():
		var dt := minf(aura_left,delta)
		aura_left -= dt
		pulse += dt
		var ally = nearest(actor,2.5)
		if ally:
			ally.ability.accelerate(dt*lamps.size()*actor.profile.get_meta("lantern_boost"))
		if pulse>=.99999:
			get_tree().call_group("combat_debug","skill_square",actor.global_position,5.0)
			pulse -= 1
			if ally:
				ally.health.heal(lamps.size())
	if status_left<=0:
		status_text = "LANTERN ×%d  ·  TORCH %d/2" % [lamps.size(),torches.size()]
	if spirit:
		status_text = "SPIRITED · 4 untuk kembali"

func fly(actor,dir: Vector3,up: bool,down: bool,delta: float):
	var motion := dir+Vector3.UP*(int(up)-int(down))
	var offset: Vector3 = spirit.global_position-actor.global_position+motion.limit_length()*9*delta
	offset.y = clampf(offset.y,.4,20)
	spirit.global_position = actor.global_position+offset
	actor.pivot.position = offset+Vector3.UP*1.56

func support_action(actor,_threat) -> int:
	if timers[0]<=0 and nearest(actor,2.5):
		return 0
	if timers[2]<=0 and nearest(actor,5,true):
		return 2
	return -1
