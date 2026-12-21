extends Node

# Shared authority-side timing for local, remote and AI survivors.
# Double precision avoids extending a long cooldown by one physics tick.
var timers := PackedFloat64Array()
var last_slot := -1
var source_profile: Resource

func data_for(actor) -> Resource:
	return source_profile if source_profile else actor.profile

func accelerate(seconds: float):
	for i in timers.size():
		timers[i] = maxf(0,timers[i]-seconds)

var casting := -1
var windup_left := 0.0
var boost_left := 0.0
var monitor_left := 0.0
var hearing := false
var status_text := ""
var status_left := 0.0
var swing_left := 0.0
const SWING_DURATION := .36

func _ready():
	timers.resize(get_parent().profile.get_meta("cooldowns").size())

func cooldowns() -> PackedFloat32Array:
	return PackedFloat32Array(Array(timers))

func request(actor, slot: int):
	if slot < 0 or slot >= timers.size() or timers[slot] > .00001:
		return
	if not actor.alive or actor.health.current <= 0 or actor.condition.is_stunned():
		return
	if casting >= 0:
		# Hear may be turned off during another skill's windup.
		if slot == 3 and hearing:
			hearing = false
		return
	timers[slot] = actor.profile.get_meta("cooldowns")[slot]
	windup_left = actor.profile.get_meta("windups")[slot]
	casting = slot
	if windup_left <= 0:
		release(actor)

func step(actor, delta: float):
	for i in timers.size():
		timers[i] = 0.0 if timers[i] <= delta+.00001 else timers[i]-delta
	boost_left = maxf(0.0, boost_left - delta)
	monitor_left = maxf(0.0, monitor_left - delta)
	status_left = maxf(0.0, status_left - delta)
	swing_left = maxf(0.0, swing_left - delta)
	if status_left <= .00001:
		status_text = ""
	if not actor.alive or actor.health.current <= 0 or actor.condition.is_stunned():
		cancel()
	elif casting >= 0:
		windup_left = maxf(0.0, windup_left - delta)
		if windup_left <= .00001:
			release(actor)

func release(actor):
	var slot := casting
	last_slot = slot
	casting = -1
	windup_left = 0
	var forward := Vector3.FORWARD.rotated(Vector3.UP,actor.pivot.rotation.y)
	var turning_off := slot==3 and hearing
	perform(actor,slot,forward)
	if not turning_off:
		actor.points_earned.emit(5)

func perform(_actor, _slot: int, _forward: Vector3):
	pass

func cancel():
	casting = -1
	windup_left = 0
	swing_left = 0
	hearing = false
