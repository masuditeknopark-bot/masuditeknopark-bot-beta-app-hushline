extends Node

const POINTS := [Vector3(-44,0,-20),Vector3(12,0,4),Vector3(-12,0,36)]
const HOLD := 4.0
var progress := [0.0,0.0,0.0]
var repaired := 0

func step(delta: float, survivors: Array, round_state):
	if round_state == null or round_state.ended:
		return
	for i in POINTS.size():
		if progress[i] >= HOLD:
			continue
		var worker
		var nearest := 1.65
		for actor in survivors:
			var distance: float = actor.global_position.distance_to(POINTS[i])
			if actor.alive and distance<nearest:
				worker = actor
				nearest = distance
		if worker:
			progress[i] = minf(HOLD,progress[i]+delta)
			if progress[i] >= HOLD:
				repaired += 1
				round_state.time_left = maxf(1.0,round_state.time_left-12.0)
				worker.points_earned.emit(25)

func caption() -> String:
	if repaired == POINTS.size():
		return "Relai 3/3 aktif"
	var nearest_completion := 0.0
	for amount in progress:
		if amount < HOLD:
			nearest_completion = maxf(nearest_completion,amount)
	return "Relai %d/3  ·  Tetap dekat 4 dtk  ·  %d%%" % [repaired,roundi(100.0*nearest_completion/HOLD)]
