extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.ability_info.pressed.emit()
	assert(game.guide.visible and not game.guide.dialog_text.is_empty())
	game.guide.hide()
	for map_index in [1,2]:
		game.map_picker.select(map_index)
		game.enter_arena()
		await physics_frame
		assert(game.stage.get_children().any(func(child): return child.get_script()==preload("res://maps/Arenas.gd").MAPS[map_index]))
		if map_index == 1:
			game.round_state.elapsed = 90.0
			for i in 6: await process_frame
			assert(game.stage.night and game.sun.light_energy < .72)
			print("PASS Dark Forest darkens at 90 seconds")
		var relay = game.stage.objectives
		game.stage.player.position = relay.POINTS[0]+Vector3(1,0,0)
		var prior: float = game.round_state.time_left
		relay.step(4,[game.stage.player],game.round_state)
		assert(relay.repaired==1 and is_equal_approx(game.round_state.time_left,prior-12))
		print("PASS arena selection and playable relay ",map_index)
		game.stage.player.health.kill()
		assert(game.stage.find_children("*","RigidBody3D",true,false).size()>=5)
		assert(game.active and game.round_state==null)
		print("PASS death spawns articulated bodies ",map_index)
		await create_timer(3.1).timeout
		assert(not game.active)
	quit()
