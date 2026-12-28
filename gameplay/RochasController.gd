extends "res://gameplay/KillerController.gd"

const Visual := preload("res://scripts/RochasVisual.gd")
const Spikes := preload("res://gameplay/RochasSpikes.gd")
const TREE_LINK := 55.0
const TREE_DIAMETER := Visual.TREE_RADIUS*2
const WAVE_RADIUS := 7.5
var trees: Array[Node3D] = []
var waves: Array[Dictionary] = []
var finale_used := false
var finale_speed := 0.0
var exit_left := 0.0
var link_count := 0
var last_labels := PackedStringArray()

func active_labels() -> PackedStringArray:
	var labels: PackedStringArray = profile.get_meta("skill_labels").duplicate()
	if not finale_ready():
		labels[5] = ""
	return labels

func match_round():
	return get_parent().get("round_state")

func finale_ready() -> bool:
	var state = match_round()
	return state != null and state.last_survivor and not state.ended and not finale_used

func finale_active() -> bool:
	var state = match_round()
	return finale_used and state != null and not state.ended

func entity_status() -> String:
	return "TREES %d/3  ·  LINK %d  ·  %s" % [trees.size(),link_count,
		("FINALE %.1f s" % finale_speed) if finale_speed>0 else ("FINALE READY" if finale_ready() else ("FINALE USED" if finale_used else "FINALE: LMS"))]

func strength_damage(amount: int) -> int:
	return roundi(amount*(1.0+.25*link_count))

func resolve_motion(direction: Vector3, speed: float, delta: float) -> Vector3:
	var motion := super.resolve_motion(direction,speed,delta)
	if casting == 3 or exit_left > 0.0:
		return Vector3.ZERO
	return motion*(1.0+.25*link_count+(.75 if finale_speed>0.0 else 0.0))

func _physics_process(delta):
	link_count = 0
	for tree in trees:
		if is_instance_valid(tree) and global_position.distance_to(tree.global_position)<=TREE_LINK:
			link_count += 1
	exit_left = maxf(0.0,exit_left-delta)
	finale_speed = maxf(0.0,finale_speed-delta)
	super._physics_process(delta)
	if not alive:
		return
	if finale_active():
		for target in get_tree().get_nodes_in_group("survivor_target"):
			if target.health.current>0:
				target.condition.darkness_left = maxf(target.condition.darkness_left,1.0)
	tick_waves(delta)
	if local_input:
		var labels := active_labels()
		if labels != last_labels:
			last_labels = labels
			controls.configure_killer(labels)

func cast_skill(slot: int):
	if exit_left > 0.0 or (slot==2 and trees.size()>=3) or (slot==3 and linked_destination()==null) or (slot==5 and not finale_ready()):
		return
	super.cast_skill(slot)

func choose_rochas_skill(distance: float, visible_target: bool) -> int:
	if finale_ready():
		return 5
	if visible_target and distance<2.55 and timers[0]<=0.0:
		return 0
	if visible_target and distance<=7.5 and timers[4]<=0.0:
		return 4
	if visible_target and distance<=Spikes.REACH and timers[1]<=0.0:
		return 1
	if trees.size()<3 and (trees.is_empty() or global_position.distance_to(trees[-1].global_position)>15.0):
		return 2
	if distance>20.0 and timers[3]<=0.0 and linked_destination()!=null:
		return 3
	return -1

func resolve_swing():
	var target = Combat.melee_target(self,swing_heading,float(profile.get_meta("tag_range")))
	var decoy = Combat.melee_target(self,swing_heading,float(profile.get_meta("tag_range")),"survivor_decoy")
	if decoy and (not target or global_position.distance_squared_to(decoy.global_position) <= global_position.distance_squared_to(target.global_position)):
		decoy.queue_free()
	elif target:
		var before: int = target.health.current
		target.health.damage(strength_damage(30),true)
		if target.health.current < before:
			target.condition.darkness_left = maxf(target.condition.darkness_left,3.0)

func perform_skill(slot: int, forward: Vector3) -> bool:
	match slot:
		1:
			var spikes := Spikes.new()
			spikes.owner_fighter = self
			spikes.cursor = global_position
			attach_effect(spikes,"rochas_spikes",Vector3.ZERO)
		2:
			if trees.size()>=3:
				return false
			return plant_tree(forward)
		3:
			return transit()
		4:
			var patch := attach_effect(Visual.build("rochas_wave"),"rochas_wave",global_position+Vector3.UP*.035)
			get_tree().call_group("combat_debug","skill_zone",patch,WAVE_RADIUS,true,1.2)
			var inside := {}
			for target in get_tree().get_nodes_in_group("survivor_target"):
				if in_wave(target,patch):
					inside[target.get_instance_id()] = true
					target.health.damage(strength_damage(20),true)
			waves.append({"patch":patch,"left":10.0,"inside":inside})
		5:
			if not finale_ready():
				return false
			finale_used = true
			finale_speed = 10.0
		_:
			return super.perform_skill(slot,forward)
	return true

func attach_effect(effect: Node3D, kind: String, at: Vector3) -> Node3D:
	effect.set_meta("effect",kind)
	effect.add_to_group("network_effect")
	get_parent().add_child(effect)
	effect.global_position = at
	return effect

func floor_at(point: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(point+Vector3.UP*1.0,point-Vector3.UP*4.0,1))

func plant_tree(forward: Vector3) -> bool:
	for angle in [0.0,.65,-.65,1.2,-1.2,PI]:
		var point := global_position+forward.rotated(Vector3.UP,angle)*(Visual.TREE_RADIUS+3.5)
		var ground := floor_at(point)
		if ground.is_empty() or ground.normal.y<.6:
			continue
		var origin: Vector3 = ground.position
		if trees.any(func(tree): return tree.global_position.distance_to(origin)<TREE_DIAMETER):
			continue
		if get_tree().get_nodes_in_group("survivor_target").any(func(target):
			var delta: Vector3 = target.global_position-origin
			return target.alive and Vector2(delta.x,delta.z).length()<Visual.TREE_RADIUS+.5):
			continue
		if safe_exit(origin) == Vector3.INF:
			continue
		trees.append(attach_effect(Visual.build("rochas_tree"),"rochas_tree",origin))
		return true
	return false

func linked_destination() -> Node3D:
	var nearest: Node3D
	var nearest_distance := INF
	for tree in trees:
		var distance := global_position.distance_to(tree.global_position)
		if distance<nearest_distance:
			nearest_distance = distance
			nearest = tree
	if nearest_distance>TREE_LINK:
		return null
	var forward := Vector3.FORWARD.rotated(Vector3.UP,pivot.rotation.y)
	var best := -INF
	var destination: Node3D
	for tree in trees:
		if (trees.size()>1 and tree==nearest) or global_position.distance_to(tree.global_position)>TREE_LINK:
			continue
		var offset := global_position.direction_to(tree.global_position)
		var score := offset.dot(forward)
		if score>best and safe_exit(tree.global_position)!=Vector3.INF:
			best = score
			destination = tree
	return destination

func safe_exit(origin: Vector3) -> Vector3:
	var start_direction := origin-global_position
	start_direction.y = 0.0
	start_direction = start_direction.normalized() if start_direction.length_squared()>.01 else Vector3.FORWARD
	for i in 16:
		var offset := start_direction.rotated(Vector3.UP,TAU*i/16.0)*(Visual.TREE_RADIUS+1.0)
		var hit := floor_at(origin+offset+Vector3.UP*.05)
		if hit.is_empty() or hit.normal.y<.6:
			continue
		var arrival: Vector3 = hit.position+Vector3.UP*.08
		if not test_move(Transform3D(global_basis,arrival),Vector3.UP*.025,null,.025,true):
			return arrival
	return Vector3.INF

func transit() -> bool:
	var tree := linked_destination()
	if tree==null:
		return false
	var arrival := safe_exit(tree.global_position)
	if arrival==Vector3.INF:
		return false
	global_position = arrival
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	exit_left = 1.0
	var pulse := attach_effect(Visual.build("rochas_exit"),"rochas_exit",arrival)
	get_tree().create_timer(1.0).timeout.connect(pulse.queue_free)
	var rise := create_tween()
	avatar.scale.x = .58
	avatar.scale.z = .58
	rise.tween_property(avatar,"scale:x",1.0,1.0).set_trans(Tween.TRANS_BACK)
	rise.parallel().tween_property(avatar,"scale:z",1.0,1.0).set_trans(Tween.TRANS_BACK)
	return true

func in_wave(target, patch: Node3D) -> bool:
	var offset: Vector3 = target.global_position-patch.global_position
	return target.health.current>0 and absf(offset.y)<1.2 and Vector2(offset.x,offset.z).length_squared()<=WAVE_RADIUS*WAVE_RADIUS

func tick_waves(delta: float):
	for index in range(waves.size()-1,-1,-1):
		var wave := waves[index]
		wave.left -= delta
		if wave.left<=0.0:
			wave.patch.queue_free()
			waves.remove_at(index)
			continue
		var inside := {}
		for target in get_tree().get_nodes_in_group("survivor_target"):
			if in_wave(target,wave.patch):
				var id := target.get_instance_id()
				inside[id] = true
				if not wave.inside.has(id):
					target.health.damage(strength_damage(10),true)
		wave.inside = inside
