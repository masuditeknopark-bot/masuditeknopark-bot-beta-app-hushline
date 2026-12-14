extends Node

signal glitch(duration: float, coverage: float)

var invisible_left := 0.0
var slow_left := 0.0

func _physics_process(delta: float):
	invisible_left = maxf(0.0,invisible_left-delta)
	slow_left = maxf(0.0,slow_left-delta)

func is_invisible() -> bool:
	return invisible_left > .00001

func speed_factor() -> float:
	return .55 if slow_left > .00001 else 1.0

func slow_for(seconds: float):
	slow_left = maxf(slow_left,seconds)
