extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for id in [0,1]:
		game.selection = id
		game.update_play_button()
		assert(game.play.text == "Practice")
		game.play.pressed.emit()
		for child in game.get_children():
			if child.get_script() == preload("res://UI/PracticeMenu.gd"):
				assert(child.visible)
				child.select(true)
		await physics_frame
		var arena = game.stage
		assert(arena.custom and not arena.hunter and arena.allies.is_empty())
		var cmd = arena.get_child(-1)
		cmd.set_open(true)
		cmd.spawn()
		cmd.cycle_role()
		cmd.spawn()
		assert(arena.allies.size()==2)
		if id == 0:
			cmd.replace_killer()
			cmd.next_killer()
			assert(arena.hunter.profile.resource_name=="1x1x1x1")
		cmd.freeze()
		cmd.toggle_cooldown()
		cmd.toggle_protection()
		cmd.restore()
		cmd.set_open(false)
		for i in 5: await physics_frame
		cmd.set_open(true)
		cmd.kill_nearest()
		assert(arena.allies.size()==1)
		if id == 0: cmd.kill_all()
		cmd.set_open(false)
		await physics_frame
		assert(not game.round_state.last_survivor)
		cmd.set_open(true)
		cmd.time_button.pressed.emit()
		cmd.set_open(false)
		for i in 4: await physics_frame
		assert(game.round_state.last_survivor and game.round_state.lms_reveal_left > 0)
		cmd.set_open(true)
		cmd.toggle_time()
		cmd.set_open(false)
		var held: float = game.round_state.time_left
		for i in 4: await physics_frame
		assert(game.round_state.time_left == held)
		cmd.set_open(true)
		cmd.toggle_time()
		cmd.set_open(false)
		for i in 4: await physics_frame
		assert(game.round_state.time_left < held)
		cmd.set_open(true)
		cmd.clear_bots()
		assert(arena.allies.is_empty() and not arena.hunter and not game.round_state.ended)
		cmd.set_open(false)
		for i in 4: await physics_frame
		assert(not game.round_state.last_survivor)
		game.round_state.finish()
		await process_frame
		await process_frame
		assert(not game.active)
	game.enter_arena()
	assert(game.stage.remaining_targets>0 and not game.stage.custom)
	print("PASS custom practice and default spawn")
	quit()
