extends Node

signal glitch(duration: float, coverage: float)

var invisible_left := 0.0
var slow_left := 0.0
var slow_factor := .55
var stun_left := 0.0

func _physics_process(delta: float):
	invisible_left = maxf(0.0,invisible_left-delta)
	slow_left = maxf(0.0,slow_left-delta)
	stun_left = maxf(0.0,stun_left-delta)

func is_invisible() -> bool:
	return invisible_left > .00001

func speed_factor() -> float:
	return slow_factor if slow_left > .00001 else 1.0

func slow_for(seconds: float, factor := .55):
	slow_factor = minf(slow_factor,factor) if slow_left > .00001 else factor
	slow_left = maxf(slow_left,seconds)

func stun(seconds: float):
	stun_left = maxf(stun_left,seconds)

func is_stunned() -> bool:
	return stun_left > .00001
