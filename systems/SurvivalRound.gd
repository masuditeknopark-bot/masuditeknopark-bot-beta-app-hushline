extends Node

signal clock_changed(seconds: int)
signal finished

const ROUND_SECONDS := 205.0
const ELIMINATION_BONUS_SECONDS := 35.0

var elapsed := 0.0
var lms_reveal_left := 0.0
var time_left := ROUND_SECONDS
const LAST_SURVIVOR_SECONDS := 89.0
var last_survivor := false
var ended := false

func _physics_process(delta: float):
	if ended:
		return
	elapsed += delta
	lms_reveal_left = maxf(0,lms_reveal_left-delta)
	var previous := ceili(time_left)
	time_left = maxf(0,time_left-delta)
	if time_left <= .00001:
		finish()
	elif previous != ceili(time_left):
		clock_changed.emit(ceili(time_left))

func update_survivors(count: int, elimination := false):
	if ended:
		return
	if count == 1:
		if not last_survivor:
			last_survivor = true
			lms_reveal_left = 6.7
			time_left = LAST_SURVIVOR_SECONDS
			if is_inside_tree():
				for actor in get_tree().get_nodes_in_group("survivor_target"):
					if actor.health.current > 0 and actor.profile.resource_name == "Caretaker":
						time_left = load("res://audio/lms_caretaker.mp3").get_length()
						break
			clock_changed.emit(ceili(time_left))
	elif count > 1 and elimination:
		add_elimination_time()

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

func banner(killer_name: String) -> String:
	if lms_reveal_left > 0:
		return "last man standing!!"
	return "This round Killer is.. "+killer_name if elapsed < 4.0 else ""

func winner(killer_won: bool) -> String:
	if killer_won:
		return "The Killer wins"
	return "The last Survivor wins" if last_survivor else "The Survivors wins"
