extends "res://gameplay/PlayerController.gd"

const Combat := preload("res://systems/CombatSystem.gd")
const Courier := preload("res://gameplay/Courier.gd")
const SWING_TIME := .24
var timers := PackedFloat32Array([0.0,0.0,0.0,0.0])
var dash_left := 0.0
var dash_heading := Vector3.ZERO
var dash_moved := false
var dash_victims: Dictionary = {}
var swing_left := 0.0
var swing_heading := Vector3.ZERO
var routes

func _ready():
	controls.configure_killer(profile.get_meta("skill_labels"))
	super._ready()
	add_to_group("killer_target")

func resolve_motion(direction: Vector3, speed: float, delta: float) -> Vector3:
	for slot in timers.size():
		timers[slot] = maxf(0,timers[slot]-delta)
	var requests: Array[int] = controls.take_killer_requests()
	if condition.is_stunned():
		dash_left = 0
		swing_left = 0
		controls.show_cooldowns(timers)
		return Vector3.ZERO
	for slot in requests:
		cast_skill(slot)
	controls.show_cooldowns(timers)
	if dash_left > .00001:
		dash_left = maxf(0,dash_left-delta)
		dash_moved = true
		return dash_heading*float(profile.get_meta("run"))*float(profile.get_meta("dash_multiplier"))
	return direction*speed

func _physics_process(delta):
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
		if previous > .15 and swing_left <= .15:
			resolve_swing()
	avatar.pose_attack(swing_progress())

func swing_progress() -> float:
	return 1.0-swing_left/SWING_TIME

func damage_dash_contacts(start: Vector3):
	var end := global_position+dash_heading*.09
	for target in Combat.line_targets(self,start,end,.50):
		var offset := target.global_position-start
		var id := target.get_instance_id()
		if offset.dot(dash_heading) < -.15 or dash_victims.has(id):
			continue
		dash_victims[id] = true
		target.health.damage(profile.get_meta("dash_damage"))

func resolve_swing():
	var target = Combat.melee_target(self,swing_heading,profile.get_meta("tag_range"))
	var glitch_seconds: float = profile.get_meta("tag_glitch_duration",0.0)
	if glitch_seconds > 0.0:
		condition.glitch.emit(glitch_seconds,.5)
	if target:
		if glitch_seconds > 0.0:
			target.condition.glitch.emit(glitch_seconds,.5)
		target.health.damage(profile.get_meta("tag_damage"))

func cast_skill(slot: int):
	if condition.is_stunned() or slot < 0 or slot >= timers.size() or timers[slot] > .00001:
		return
	var forward := Vector3.FORWARD.rotated(Vector3.UP,pivot.rotation.y)
	if perform_skill(slot,forward):
		timers[slot] = profile.get_meta("cooldowns")[slot]

func perform_skill(slot: int, forward: Vector3) -> bool:
	match slot:
		0:
			swing_heading = forward
			swing_left = SWING_TIME
		1:
			if not is_on_floor():
				return false
			dash_heading = forward
			dash_left = profile.get_meta("dash_duration")
			dash_victims.clear()
		2:
			for i in 2:
				var courier := Courier.new()
				courier.profile = profile
				courier.position = position
				courier.pace += .55*i
				courier.routes = routes
				get_parent().add_child(courier)
		3:
			for survivor in get_tree().get_nodes_in_group("survivor_target"):
				survivor.reveal(profile.get_meta("reveal_duration"))
	return true
