extends "res://gameplay/PlayerController.gd"

const Combat := preload("res://systems/CombatSystem.gd")
const Courier := preload("res://gameplay/Courier.gd")
const SWING_TIME := .24
const SWING_RECOVERY := .15
var timers := PackedFloat32Array()
var windups := PackedFloat32Array()
var casting := -1
var windup_left := 0.0
var dash_left := 0.0
var dash_heading := Vector3.ZERO
var dash_moved := false
var dash_victims: Dictionary = {}
var demonic_left := 0.0

func damage_multiplier() -> int:
	return 2 if demonic_left > 0.0 else 1
var swing_left := 0.0
var swing_heading := Vector3.ZERO
var routes

func _ready():
	timers.resize(profile.get_meta("skill_labels").size())
	windups = profile.get_meta("windups",PackedFloat32Array())
	controls.configure_killer(profile.get_meta("skill_labels"))
	super._ready()
	add_to_group("killer_target")

func resolve_motion(direction: Vector3, speed: float, delta: float) -> Vector3:
	for slot in timers.size():
		timers[slot] = maxf(0,timers[slot]-delta)
		if timers[slot] < .0005:
			timers[slot] = 0
	var requests: Array[int] = controls.take_killer_requests()
	controls.show_cooldowns(timers)
	if condition.is_stunned():
		casting = -1
		windup_left = 0
		dash_left = 0
		swing_left = 0
		return Vector3.ZERO
	# Keep aim live during the windup. Only the authoritative fighter commits a cast.
	if casting >= 0:
		windup_left = maxf(0.0,windup_left-delta)
		if windup_left <= .00001:
			var slot := casting
			casting = -1
			windup_left = 0
			if perform_skill(slot,Vector3.FORWARD.rotated(Vector3.UP,pivot.rotation.y)) and slot>0:
				points_earned.emit(10)
	for slot in requests:
		cast_skill(slot)
	if not requests.is_empty():
		controls.show_cooldowns(timers)
	if dash_left > .00001:
		dash_left = maxf(0,dash_left-delta)
		dash_moved = true
		return dash_heading*float(profile.get_meta("run"))*float(profile.get_meta("dash_multiplier"))
	if demonic_left > 0.0 and is_equal_approx(speed,float(profile.get_meta("walk"))):
		speed *= .999999999999
	return direction*speed

func _physics_process(delta):
	if demonic_left > 0.0:
		demonic_left = maxf(0.0,demonic_left-delta)
		if demonic_left <= 0.0:
			stamina.maximum = float(profile.get_meta("stamina",115.0))
			stamina.current = minf(stamina.current,stamina.maximum)
	var dash_start := global_position
	dash_moved = false
	super._physics_process(delta)
	if dash_moved:
		damage_dash_contacts(dash_start)
		if is_on_wall():
			dash_left = 0
	if swing_left > 0:
		var previous := swing_left
		swing_left = maxf(0,swing_left-delta)
		avatar.rotation.y = atan2(swing_heading.x,swing_heading.z)
		if previous > SWING_RECOVERY and swing_left <= SWING_RECOVERY:
			resolve_swing()
	elif casting >= 0:
		avatar.rotation.y = pivot.rotation.y+PI
	avatar.pose_attack(swing_progress())

func swing_progress() -> float:
	if casting >= 0:
		var progress := 1.0-windup_left/windups[casting]
		return progress*(1.0-SWING_RECOVERY/SWING_TIME) if casting==0 else progress*.24
	return 1.0-swing_left/SWING_TIME

func damage_dash_contacts(start: Vector3):
	var end := global_position+dash_heading*.09
	for target in Combat.line_targets(self,start,end,float(profile.get_meta("dash_radius",.50))):
		var offset := target.global_position-start
		var id := target.get_instance_id()
		if offset.dot(dash_heading) < -.15 or dash_victims.has(id):
			continue
		dash_victims[id] = true
		target.health.damage(int(profile.get_meta("dash_damage"))*damage_multiplier(),true)
		target.health.ignite(profile.get_meta("burn_duration"),int(profile.get_meta("dash_burn_damage"))*damage_multiplier())
	for decoy in Combat.line_targets(self,start,end,float(profile.get_meta("dash_radius",.50)),"survivor_decoy"):
		decoy.queue_free()

func resolve_swing():
	var reach: float = profile.get_meta("tag_range")
	var target = Combat.melee_target(self,swing_heading,reach)
	var decoy = Combat.melee_target(self,swing_heading,reach,"survivor_decoy")
	var glitch_seconds: float = profile.get_meta("tag_glitch_duration",0.0)
	if decoy and (not target or global_position.distance_squared_to(decoy.global_position) <= global_position.distance_squared_to(target.global_position)):
		decoy.queue_free()
	elif target:
		if glitch_seconds > 0.0:
			target.condition.glitch.emit(glitch_seconds,.5)
		target.health.damage(int(profile.get_meta("tag_damage"))*damage_multiplier(),true)

var minimum_attack_cooldown := 0.0

func cast_skill(slot: int):
	if condition.is_stunned() or casting >= 0 or dash_left > .00001:
		return
	if slot < 0 or slot >= timers.size() or timers[slot] > .00001:
		return
	if slot < windups.size() and windups[slot] > 0:
		if slot == 1 and not is_on_floor():
			return
		casting = slot
		windup_left = windups[slot]
	elif not perform_skill(slot,Vector3.FORWARD.rotated(Vector3.UP,pivot.rotation.y)):
		return
	elif slot>0:
		points_earned.emit(10)
	timers[slot] = profile.get_meta("cooldowns")[slot]
	if slot == 0:
		timers[slot] = maxf(timers[slot],minimum_attack_cooldown)

func perform_skill(slot: int, forward: Vector3) -> bool:
	match slot:
		0:
			swing_heading = forward
			if not windups.is_empty() and windups[0] > 0.0:
				# The windup already includes the forward stroke. Hit now, once.
				swing_left = SWING_RECOVERY
				resolve_swing()
			else:
				swing_left = SWING_TIME
		1:
			dash_heading = forward
			dash_left = profile.get_meta("dash_duration")
			dash_victims.clear()
		2:
			for side in [-1,1]:
				var courier := Courier.new()
				courier.profile = profile
				courier.summoner = self
				var offset: Vector3 = forward.cross(Vector3.UP)*(1.1*side)
				var wall := KinematicCollision3D.new()
				if test_move(global_transform,offset,wall):
					offset = wall.get_travel()
				courier.position = position+offset
				courier.routes = routes
				get_parent().add_child(courier)
		3:
			if not profile.has_meta("demonic_duration"):
				return false
			demonic_left = float(profile.get_meta("demonic_duration"))
			stamina.maximum = 120.0
			for survivor in get_tree().get_nodes_in_group("survivor_target"):
				if survivor.health.current > 0:
					survivor.condition.darkness_left = demonic_left
	return true
