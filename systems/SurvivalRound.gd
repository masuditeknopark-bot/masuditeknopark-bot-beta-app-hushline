extends Node

signal clock_changed(seconds: int)
signal finished

const ROUND_SECONDS := 205.0
const ELIMINATION_BONUS_SECONDS := 35.0

var time_left := ROUND_SECONDS
var ended := false

func _physics_process(delta: float):
	if ended:
		return
	var previous := ceili(time_left)
	time_left = maxf(0,time_left-delta)
	if time_left <= .00001:
		finish()
	elif previous != ceili(time_left):
		clock_changed.emit(ceili(time_left))

func add_elimination_time():
	if ended:
		return
	time_left += ELIMINATION_BONUS_SECONDS
	clock_changed.emit(ceili(time_left))

func finish():
	if ended:
		return
	ended = true
	time_left = 0
	clock_changed.emit(0)
	finished.emit()
