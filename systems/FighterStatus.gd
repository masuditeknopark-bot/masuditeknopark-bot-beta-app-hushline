extends Node

signal glitch(duration: float, coverage: float)

const STUN_IMMUNITY_SECONDS := 6.7

var stun_immunity_left := 0.0
var helpless_left := 0.0
var darkness_left := 0.0
var stun_immune := false
var grabbed := false
var control_immunity_left := 0.0
var atropa: Array[float] = []
var invisible_left := 0.0
var slow_left := 0.0
var slow_factor := .55
var stun_left := 0.0
var flash_left := 0.0
var blind_left := 0.0
var haste_left := 0.0
var pending_slow := 0.0
var pending_factor := 1.0

func _physics_process(delta: float):
	helpless_left = maxf(0,helpless_left-delta)
	darkness_left = maxf(0.0,darkness_left-delta)
	control_immunity_left = maxf(0.0,control_immunity_left-delta)
	for i in range(atropa.size()-1,-1,-1):
		atropa[i] -= delta
		if atropa[i] <= 0:
			atropa.remove_at(i)
	invisible_left = maxf(0.0,invisible_left-delta)
	slow_left = maxf(0.0,slow_left-delta)
	stun_immunity_left = maxf(0.0,stun_immunity_left-delta)
	if stun_left > 0:
		stun_left = maxf(0.0,stun_left-delta)
		if stun_left <= .00001:
			stun_left = 0.0
			stun_immunity_left = STUN_IMMUNITY_SECONDS
	blind_left = maxf(0.0,blind_left-delta)
	flash_left = maxf(0.0,flash_left-delta)
	haste_left = maxf(0.0,haste_left-delta)
	if not is_stunned() and pending_slow > 0:
		slow_for(pending_slow,pending_factor)
		pending_slow = 0

func add_atropa(count: int, duration := 30.0):
	for i in maxi(0,count):
		atropa.append(duration)

func consume_atropa() -> int:
	var count := atropa.size()
	atropa.clear()
	return count

func is_invisible() -> bool:
	return invisible_left > .00001

func speed_factor() -> float:
	var factor := slow_factor if slow_left > .00001 else 1.0
	return factor * (1.5 if haste_left > .00001 else 1.0)

func slow_for(seconds: float, factor := .55):
	slow_factor = minf(slow_factor,factor) if slow_left > .00001 else factor
	slow_left = maxf(slow_left,seconds)

func slow_after_stun(seconds: float, factor: float):
	pending_slow = seconds
	pending_factor = factor

var stun_duration_multiplier := 1.0

func stun(seconds: float) -> bool:
	if stun_immune or seconds <= 0 or control_immunity_left > 0 or stun_immunity_left > .00001 or is_stunned():
		return false
	stun_left = seconds*stun_duration_multiplier
	return true

func blind(seconds: float):
	if control_immunity_left <= 0:
		blind_left = maxf(blind_left,seconds)

func is_stunned() -> bool:
	return grabbed or (not stun_immune and stun_left > .00001)
