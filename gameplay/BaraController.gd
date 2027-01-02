extends "res://gameplay/KillerController.gd"

var ricochet := false
var tag_left := 0.0
var recast_left := 0.0
var recasts := 0
var couriers: Array[Node] = []
var order_target: Node3D

func entity_status() -> String:
	if condition.helpless_left > 0:
		return "HELPLESS  %.1f" % condition.helpless_left
	if recast_left > 0:
		return "RECAST  %.1f" % recast_left
	return "RICOCHET" if ricochet else "PHASE"

func followup(slot: int) -> bool:
	return (slot == 2 and recast_left > 0) or (slot == 3 and couriers.any(is_instance_valid))

func cast_skill(slot: int):
	if condition.helpless_left > 0 or condition.is_stunned() or casting >= 0 or dash_left > 0:
		return
	if recast_left > 0:
		if slot == 2:
			recasts += 1
			recast_left = 0
			casting = 2
			windup_left = .05
		return
	if slot == 4:
		ricochet = not ricochet
		return
	if slot == 3 and followup(3):
		order_delivery()
		return
	super.cast_skill(slot)

func _unhandled_input(event):
	super._unhandled_input(event)
	if not local_input or not alive or not followup(3) or condition.is_stunned() or condition.helpless_left > 0:
		return
	if event is InputEventScreenTouch and event.pressed and controls.fingers.get(event.index) == "look":
		order_delivery(camera.project_ray_normal(event.position),.998)

func order_delivery(aim := Vector3.ZERO, threshold := .94):
	var best := threshold
	if aim.is_zero_approx():
		aim = -pivot.global_basis.z
	var chosen: Node3D
	var origin := camera.global_position if camera else pivot.global_position
	for target in get_tree().get_nodes_in_group("survivor_target"):
		if not target.alive or target.condition.is_invisible():
			continue
		var center: Vector3 = target.collider.global_position
		var score := aim.dot(origin.direction_to(center))
		if score > best and Combat.clear_ray(get_world_3d(),origin,center):
			best = score
			chosen = target
	if chosen:
		clear_order()
		order_target = chosen
		var marker := Label3D.new()
		marker.name = "DeliveryTarget"
		marker.text = "▼"
		marker.font_size = 90
		marker.modulate = Color.RED
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.position.y = 2.8
		chosen.add_child(marker)

func clear_order():
	if is_instance_valid(order_target):
		var marker := order_target.get_node_or_null("DeliveryTarget")
		if marker:
			order_target.remove_child(marker)
			marker.queue_free()
	order_target = null

func perform_skill(slot: int, forward: Vector3) -> bool:
	match slot:
		0:
			tag_left = .3
			swing_left = SWING_RECOVERY
			swing_heading = forward
		1:
			var brick := preload("res://gameplay/CorruptNature.gd").new()
			brick.ricochet = ricochet
			brick.summoner = self
			brick.position = position+Vector3.UP*1.1
			brick.heading = forward
			if camera:
				var aim := -camera.global_basis.z
				var origin := camera.global_position
				var end := origin+aim*80
				# Phase ignores cover even when the camera is pressed against a wall.
				if ricochet:
					var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,end,1))
					end = hit.get("position",end)
				var nearest := origin.distance_to(end)
				for actor in get_tree().get_nodes_in_group("survivor_target"):
					if not actor.alive: continue
					var center: Vector3 = actor.collider.global_position
					var distance := (center-origin).dot(aim)
					if distance > 0 and distance < nearest and (origin+aim*distance).distance_to(center) < .65:
						nearest = distance
						end = origin+aim*distance
				brick.heading = (global_position+Vector3.UP*1.1).direction_to(end)
			get_parent().add_child(brick)
		2:
			super.perform_skill(1,forward)
			if recasts > 0: dash_left = .9 if recasts == 1 else .675
		3:
			couriers.clear()
			super.perform_skill(2,forward)
			for unit in get_tree().get_nodes_in_group("network_effect"):
				if unit is Courier and unit.summoner == self:
					couriers.append(unit)
		5:
			return super.perform_skill(3,forward)
		_:
			return false
	return true

func resolve_motion(direction: Vector3, speed: float, delta: float) -> Vector3:
	var remaining := dash_left
	var motion := super.resolve_motion(direction,speed,delta)
	if dash_moved:
		var fraction := minf(1.0,remaining/delta) if remaining > 0 else 1.0
		return dash_heading*(33.6 if recasts > 0 else 25.2)*fraction
	return motion*(.75 if recast_left > 0 else 1.0)

func missed_recast():
	condition.helpless_left = 3
	condition.slow_for(3,.9)
	recasts = 0

func damage_dash_contacts(start: Vector3):
	for victim in Combat.line_targets(self,start,global_position+dash_heading*.09,.6):
		if (victim.global_position-start).dot(dash_heading) < -.15:
			continue
		victim.health.damage((int(profile.get_meta("dash_damage"))-5*recasts)*damage_multiplier(),true)
		victim.health.ignite(8,2*damage_multiplier())
		victim.reveal(9)
		victim.move_and_collide(dash_heading*(1.6+.8*recasts))
		dash_left = 0
		recasts = 0
		return
	if is_on_wall() and recasts < 2:
		dash_left = 0
		recast_left = 1.5
		move_and_collide(-dash_heading*.65)
	elif (dash_left <= .00001 or is_on_wall()) and recasts > 0:
		missed_recast()

func _physics_process(delta):
	if condition.is_stunned():
		tag_left = 0
		recast_left = 0
		recasts = 0
	if recast_left > 0 or recasts > 0:
		stamina.recovery_delay = delta*2
	if recast_left > 0:
		recast_left = maxf(0,recast_left-delta)
		if recast_left == 0 and recasts > 0:
			missed_recast()
	super._physics_process(delta)
	if tag_left > 0:
		tag_left = maxf(0,tag_left-delta)
		var reach: float = profile.get_meta("tag_range")
		if Combat.melee_target(self,swing_heading,reach) or Combat.melee_target(self,swing_heading,reach,"survivor_decoy"):
			resolve_swing()
			tag_left = 0
	if is_instance_valid(order_target) and (not order_target.alive or not followup(3)):
		clear_order()
	if local_input and (recast_left > 0 or followup(3)):
		controls.show_cooldowns(displayed_times())

func displayed_times() -> PackedFloat32Array:
	var shown := timers.duplicate()
	if recast_left > 0: shown[2] = 0
	if followup(3): shown[3] = 0
	return shown
