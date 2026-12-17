extends "res://gameplay/KillerController.gd"

const Plant := preload("res://gameplay/AzurePlant.gd")
const Effects := preload("res://scripts/EffectVisuals.gd")
var golem_labels := PackedStringArray(["PUMMELING","BLOOMING","UNEARTHING","BURROWING",""])
var golem_windups := PackedFloat32Array([0,.7,0,0,0])
var golem_cooldowns := PackedFloat32Array([1.8,7,6,2.5,0])

var bulbs: Array[Node3D] = []
var vines: Array[Node3D] = []
var oblation := 0
var golem := false
var golem_time := 0.0
var azure_stamina: RefCounted
var golem_stamina: RefCounted
var body_marker: Node3D
var azure_timers := PackedFloat32Array()
var golem_timers := PackedFloat32Array([0,0,0,0,0])
var swap_left := 0.0
var strike_left := 0.0
var strike_hits := {}
var grab_preview: Node3D
var grab_left := 0.0
var grabbed: Node3D
var grab_heading := Vector3.ZERO
var fissures: Array[Node3D] = []

func _ready():
	super._ready()
	azure_stamina = stamina
	golem_stamina = preload("res://systems/Stamina.gd").new()
	golem_stamina.maximum = 50.0
	golem_stamina.current = 50.0

func active_labels() -> PackedStringArray:
	return golem_labels if golem else profile.get_meta("skill_labels")

func entity_status() -> String:
	return "GOLEM  %.1f dtk" % golem_time if golem else "OBLATION  %d / 15   ·   GOLEM  %.1f dtk" % [oblation,golem_time]

func cast_skill(slot: int):
	if slot < 0 or slot >= timers.size() or casting >= 0 or condition.is_stunned() or timers[slot] > .00001 or grab_left > 0:
		return
	var forward := Vector3.FORWARD.rotated(Vector3.UP,pivot.rotation.y)
	if golem:
		if slot == 4 or (slot == 3 and swap_left > 0):
			return
	elif slot == 4:
		if swap_left > 0 or (golem_time <= 0 and oblation < 15):
			return
	elif slot in [1,2]:
		var plants := bulbs if slot == 1 else vines
		if plants.size() >= 3 or not is_on_floor():
			return
	var cooldowns: PackedFloat32Array = golem_cooldowns if golem else profile.get_meta("cooldowns")
	if not golem and slot == 4 and golem_time > 0:
		set_golem(true)
		return
	if windups[slot] > 0:
		timers[slot] = cooldowns[slot]
		casting = slot
		windup_left = windups[slot]
		if not golem and slot == 3:
			grab_preview = Effects.azure_effect(self,&"azure_cone",global_position,1.0)
	elif perform_skill(slot,forward) and slot != 3:
		timers[slot] = cooldowns[slot]

func resolve_motion(direction: Vector3, speed: float, delta: float) -> Vector3:
	if golem:
		speed = 9.0 if is_equal_approx(speed,float(profile.get_meta("run"))) else 2.7
	var motion := super.resolve_motion(direction,speed,delta)
	return Vector3.ZERO if grab_left > 0 else motion

func _physics_process(delta):
	if not alive:
		return
	swap_left = maxf(0,swap_left-delta)
	for i in (azure_timers.size() if golem else golem_timers.size()):
		if golem:
			azure_timers[i] = maxf(0,azure_timers[i]-delta)
		else:
			golem_timers[i] = maxf(0,golem_timers[i]-delta)
	if golem:
		golem_time = maxf(0,golem_time-delta)
		if golem_time <= 0:
			set_golem(false)
	super._physics_process(delta)
	if grab_left > 0:
		avatar.rotation.y = atan2(grab_heading.x,grab_heading.z)
	if strike_left > 0:
		strike_left -= delta
		perforate()
	if is_instance_valid(grab_preview):
		if casting == 3 and not golem:
			grab_preview.global_position = global_position
			grab_preview.rotation.y = pivot.rotation.y+PI
		else:
			grab_preview.queue_free()
			grab_preview = null
	if grab_left > 0:
		grab_left -= delta
		if grab_left <= 0:
			finish_grab()
	for i in range(fissures.size()-1,-1,-1):
		var fissure := fissures[i]
		if not is_instance_valid(fissure):
			fissures.remove_at(i)
			continue
		var direction := fissure.global_basis.z.normalized()
		for target in get_tree().get_nodes_in_group("survivor_target"):
			if inside_line(target,fissure.global_position-direction*9,direction,18,1.0):
				target.condition.slow_for(.2,.28)

func swing_progress() -> float:
	return 1.0-grab_left/.55 if grab_left>0 else super.swing_progress()

func perform_skill(slot: int, forward: Vector3) -> bool:
	if golem:
		match slot:
			0:
				var target = Combat.melee_target(self,forward,2.55)
				if target:
					target.health.damage(26+target.condition.atropa.size())
				swing_heading = forward
				swing_left = SWING_RECOVERY
			1: bloom()
			2: unearth(forward)
			3: set_golem(false)
		return true
	match slot:
		0:
			swing_heading = forward
			swing_left = SWING_RECOVERY
			strike_hits.clear()
			strike_left = .25
			perforate()
		1,2:
			plant(slot == 2,forward)
		3:
			grabbed = Combat.melee_target(self,forward,INF,"survivor_target",INF)
			if grabbed:
				grab_heading = forward
				grab_left = .55
				health.invulnerable_left = 1.05
				condition.control_immunity_left = 1.05
				condition.stun_left = 0.0
				grabbed.condition.stun(.55)
				Effects.azure_trace(self,global_position+Vector3.UP,grabbed.global_position+Vector3.UP,&"azure_tether",.55)
		4:
			oblation -= 15
			golem_time = 45.0
			set_golem(true)
	return true

func perforate():
	for target in Combat.line_targets(self,global_position,global_position+swing_heading*2.55,.85):
		if strike_hits.has(target):
			continue
		strike_hits[target] = true
		var stacks: int = target.condition.consume_atropa()
		oblation += stacks
		target.health.damage(22+stacks)
	for vine in vines:
		if vine.global_position.distance_to(global_position) <= 3.5:
			vine.trigger()
	for bulb in bulbs:
		if bulb.global_position.distance_to(global_position) <= 3.5:
			bulb.shot_left = 0.0

func plant(vine: bool, forward: Vector3):
	var point := global_position+forward*1.5
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*.6,point-Vector3.UP*.85,1))
	if hit.is_empty() or not Combat.clear_path(get_world_3d(),global_position,point):
		return
	var node := Plant.new()
	node.vine = vine
	get_parent().add_child(node)
	node.global_position = hit.position
	var plants := vines if vine else bulbs
	plants.append(node)

func finish_grab():
	if not is_instance_valid(grabbed) or not grabbed.alive:
		return
	# Clear the floor contact before sweeping the horizontal throw.
	grabbed.move_and_collide(Vector3.UP*.05)
	grabbed.move_and_collide(grab_heading*3.6)
	grabbed.reset_physics_interpolation()
	var landing := grabbed.global_position
	grabbed.health.damage(15)
	for target in get_tree().get_nodes_in_group("survivor_target"):
		if target != grabbed and landing.distance_to(target.global_position)<=2.4 and Combat.clear_path(get_world_3d(),landing,target.global_position):
			target.health.damage(4)
	grabbed = null

func set_golem(active: bool):
	if active == golem:
		return
	casting = -1
	windup_left = 0.0
	swap_left = 2.5
	var point := global_position
	var previous := body_marker
	if is_instance_valid(previous):
		var destination := previous.global_position
		if not test_move(Transform3D(global_basis,destination+Vector3.UP*.05),Vector3.ZERO):
			global_position = destination+Vector3.UP*.05
			reset_physics_interpolation()
		previous.queue_free()
	if active or golem_time > 0:
		body_marker = Effects.azure_effect(self,&"azure_body" if active else &"azure_statue",point)
	else:
		body_marker = null
	if active:
		azure_timers = timers
		timers = golem_timers
		timers[3] = 2.5
	else:
		golem_timers = timers
		timers = azure_timers
		timers[4] = 2.5
	golem = active
	windups = golem_windups if active else profile.get_meta("windups")
	stamina = golem_stamina if active else azure_stamina
	avatar.set_golem(active)
	controls.configure_killer(active_labels())

func bloom():
	Effects.azure_effect(self,&"azure_bloom",global_position,.45)
	for target in get_tree().get_nodes_in_group("survivor_target"):
		var distance: float = target.global_position.distance_to(global_position)
		if distance <= 4.5 and Combat.clear_path(get_world_3d(),global_position,target.global_position):
			target.condition.stun(1.0)
			target.health.damage(maxi(1,roundi(35*(1.0-distance/4.5))))

func inside_line(target: Node3D, origin: Vector3, direction: Vector3, reach: float, width: float) -> bool:
	var offset := target.global_position-origin
	var along := offset.dot(direction)
	return along >= 0 and along <= reach and (offset-direction*along).length() <= width

func unearth(forward: Vector3):
	var origin := global_position
	fissures.append(Effects.azure_trace(self,origin,origin+forward*18,&"azure_fissure",5.0))
	for target in get_tree().get_nodes_in_group("survivor_target"):
		if inside_line(target,origin,forward,18,1.15):
			target.move_and_collide(forward*2.7)
			target.reset_physics_interpolation()
			target.condition.stun(.85)
			target.condition.slow_after_stun(2.0,.35)
			target.health.damage(15)

func choose_azure_skill(distance: float, visible_target: bool) -> int:
	if golem:
		if visible_target and distance < 2.8 and timers[0] <= 0:
			return 0
		if visible_target and distance < 4.5 and timers[1] <= 0:
			return 1
		return 2 if distance < 18 and timers[2] <= 0 else -1
	if visible_target and distance < 2.8 and timers[0] <= 0:
		return 0
	if swap_left <= 0 and timers[4] <= 0 and (oblation >= 15 or golem_time > 0):
		return 4
	if visible_target and distance < 3.5 and timers[3] <= 0:
		return 3
	if visible_target and distance < Plant.BULB_RADIUS and bulbs.size()<3 and timers[1]<=0:
		return 1
	if visible_target and distance < Plant.VINE_RADIUS and vines.size()<3 and timers[2]<=0:
		return 2
	return 3 if visible_target and timers[3]<=0 else -1
