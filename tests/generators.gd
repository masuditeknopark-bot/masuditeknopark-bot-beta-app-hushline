extends "res://tests/killer.gd"

const Puzzle := preload("res://UI/GeneratorPuzzle.gd")
var points := 0

func run():
	for action in ["left","right","forward","back"]:
		if not InputMap.has_action(action): InputMap.add_action(action)
	var clock := preload("res://systems/SurvivalRound.gd").new()
	root.add_child(clock)
	var stage := preload("res://systems/MapManager.gd").new()
	stage.round_state = clock
	stage.hunter_profile_index = 10
	root.add_child(stage)
	await process_frame
	var objectives = stage.objectives
	var panel = objectives.panel
	var player = stage.player
	var now := clock.time_left
	player.points_earned.connect(func(amount): points += amount)
	check(objectives.machines.size() == 7,"Noli spawns five real and two fake generators")
	var lock = objectives.machines[6]
	player.position = lock.position+Vector3.FORWARD*1.4
	objectives.update_player(.1)
	check(not panel.visible,"cannot repair from behind")
	player.position = lock.position+Vector3.RIGHT*1.6
	objectives.update_player(.1)
	var button = panel.size*.5+Vector2(0,56)+panel.HOLD_AREA.get_center()
	touch(panel,1,button,true)
	objectives.update_player(.9)
	check(not panel.active,"hold duration enforced")
	objectives.update_player(.11)
	touch(panel,1,button,false)
	check(panel.active,"touch opens puzzle")
	panel.needle = panel.target
	panel.strike()
	panel.needle = panel.target+PI
	panel.strike()
	check(panel.hits == 0,"lock miss resets hits")
	for i in 35:
		panel.needle = panel.target
		panel.strike()
	check(not panel.active and lock.progress == 0 and objectives.hallucination == 3 and points == 0 and clock.time_left == now,"fake resets and distorts without reward")
	var cog = objectives.machines.filter(func(m): return m.kind == Puzzle.GEARS)[0]
	player.position = cog.position+Vector3.BACK*1.45
	objectives.update_player(.1)
	check(not panel.offered,"gear required")
	for item in objectives.pickups:
		player.position = item.position-Vector3.UP*.85
		objectives.update_player(.1)
	player.position = cog.position+Vector3.BACK*1.45
	objectives.update_player(.1)
	key(panel,KEY_T)
	objectives.update_player(1)
	for layer in 5:
		var dir: int = panel.direction
		var center = panel.size*.5+Vector2(0,56)
		touch(panel,0,center+Vector2(100,0),true)
		for i in range(1,17):
			panel.drag(Vector2.from_angle(dir*i*TAU/16.)*100)
		touch(panel,0,center,false)
	check(not panel.active and objectives.gears == 0 and cog.progress == 5 and points == 10 and is_equal_approx(clock.time_left,now-12),"spin and consume five gears")
	var grid = objectives.machines.filter(func(m): return m.kind == Puzzle.DOTS)[0]
	player.position = grid.position+Vector3.LEFT*1.65
	objectives.update_player(.1)
	key(panel,KEY_T)
	objectives.update_player(1)
	for kind in [Puzzle.DOTS,Puzzle.BLOBS]:
		panel.kind = kind
		panel.board.blobs = kind == Puzzle.BLOBS
		panel.board.dots.assign([Vector2(-132,-116),Vector2(0,-116),Vector2(-88,-72),Vector2(-88,16)])
		panel.board.paths.assign([PackedVector2Array(),PackedVector2Array()])
		var center = panel.size*.5+Vector2(0,56)
		for i in [0,2]:
			touch(panel,0,center+panel.board.dots[i],true)
			touch(panel,0,center+panel.board.dots[i+1],false)
	check(grid.progress == 2 and points == 14,"drag numbered pairs in grid and freehand")
	player.health.damage(1)
	check(not panel.active and grid.progress == 2,"damage cancels, completed layers persist")
	objectives.update_player(.1)
	key(panel,KEY_T)
	objectives.update_player(1)
	player.controls.stick = Vector2.RIGHT
	objectives.update_player(.1)
	check(not panel.active,"moving cancels")
	player.controls.stick = Vector2.ZERO
	for m in objectives.machines.slice(0,5):
		while m.progress < 5: objectives.advance(m,player,clock)
	check(points == 50 and objectives.repaired == 5 and is_equal_approx(clock.time_left,now-60),"25 layers, 50 PP, 60 seconds saved")
	quit(failures)
