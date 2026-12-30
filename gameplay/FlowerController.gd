extends "res://gameplay/KillerController.gd"

const Roster := preload("res://characters/Roster.gd")
var victims: Array[Resource] = []
var choosing := false
var disguised := false
var skin_left := 0.0
var return_left := 0.0
var mimic := -1
var previous := PackedStringArray()

func _ready():
	super._ready()
	stamina.sprint_seconds = 6.0
	refresh_labels()

func active_labels() -> PackedStringArray:
	if disguised:
		return PackedStringArray(["HIT","EXPLODE",""])
	var labels: PackedStringArray = profile.get_meta("skill_labels").duplicate()
	if choosing:
		labels[2] = "CANCEL"
		for victim in victims:
			labels.append(victim.resource_name)
	elif victims.is_empty():
		labels[2] = "LOCKED"
	return labels

func refresh_labels():
	var labels := active_labels()
	if labels != previous:
		controls.configure_killer(labels)
		previous = labels

func displayed_times() -> PackedFloat32Array:
	if disguised:
		return PackedFloat32Array([0,0,0])
	var shown := timers.duplicate()
	shown.resize(active_labels().size())
	return shown

func cast_skill(slot: int):
	if condition.is_stunned() or casting>=0 or return_left>0:
		return
	if disguised:
		if slot in [0,1]:
			if slot == 0 and minimum_attack_cooldown > 0:
				if timers[0] > .00001:
					return
				timers[0] = minimum_attack_cooldown
			casting = slot
			windup_left = .1 if slot==0 else .5
		return
	if slot==2:
		if not victims.is_empty() and timers[2]<=0:
			choosing = not choosing
	elif slot>=3:
		if choosing and slot-3<victims.size() and timers[2]<=0:
			mimic = Roster.PROFILES.find(victims[slot-3])
			disguised = true
			choosing = false
			skin_left = 10
			timers[2] = 44
			windups = PackedFloat32Array([.1,.5,0])
			points_earned.emit(10)
	elif slot in [0,1]:
		super.cast_skill(slot)
	refresh_labels()

func revert(expired := false):
	disguised = false
	mimic = -1
	skin_left = 0
	casting = -1
	windup_left = 0
	return_left = 1.0 if expired else 0.0
	windups = profile.get_meta("windups")
	refresh_labels()

func strike(target, amount: int):
	if not is_instance_valid(target) or target.health.current<=0:
		return
	var body: Resource = target.profile
	target.health.damage(amount,true)
	if target.health.current<=0 and body in Roster.PROFILES and body not in victims:
		victims.append(body)

func perform_skill(slot: int, forward: Vector3) -> bool:
	if disguised:
		revert()
		if slot==0:
			strike(Combat.melee_target(self,forward,profile.get_meta("tag_range"),"survivor_target",2.2),randi_range(10,25))
		else:
			get_tree().call_group("combat_debug","skill_zone",self,profile.get_meta("explode_radius"))
			for target in get_tree().get_nodes_in_group("survivor_target"):
				if global_position.distance_to(target.global_position)<=profile.get_meta("explode_radius"):
					strike(target,30)
			avatar.burst()
	elif slot==0:
		swing_heading = forward
		swing_left = SWING_RECOVERY
		strike(Combat.melee_target(self,forward,profile.get_meta("tag_range"),"survivor_target",2.2),randi_range(20,28))
	else:
		for target in get_tree().get_nodes_in_group("survivor_target"):
			target.reveal(5.0)
	refresh_labels()
	return true

func resolve_motion(direction: Vector3, speed: float, delta: float) -> Vector3:
	if disguised and speed>4:
		speed = 9.9
	return super.resolve_motion(direction,speed,delta)

func _physics_process(delta):
	return_left = maxf(0,return_left-delta)
	if disguised:
		skin_left -= delta
		if condition.is_stunned() or skin_left<=0:
			revert(not condition.is_stunned())
	super._physics_process(delta)
	if avatar.current != mimic:
		fighter_bars.position.y = 2.35 if disguised else float(profile.get_meta("visual_height"))+.45
	avatar.show_body(mimic,return_left)
	controls.show_cooldowns(displayed_times())

func entity_status() -> String:
	if disguised:
		return "SKIN   %.1f s" % skin_left
	return "Pilih korban" if choosing else "SKIN   %d" % victims.size()

func flower_bot(distance: float) -> int:
	if disguised:
		return 1 if distance<=profile.get_meta("explode_radius") else -1
	if choosing:
		return 3+randi()%victims.size()
	if distance<profile.get_meta("tag_range") and timers[0]<=0:
		return 0
	if not victims.is_empty() and timers[2]<=0 and distance<24:
		return 2
	return 1 if timers[1]<=0 else -1
