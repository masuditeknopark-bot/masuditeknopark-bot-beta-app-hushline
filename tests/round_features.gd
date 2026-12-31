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
	for map_index in game.Arenas.MAPS.size():
		game.map_picker.select(map_index)
		game.enter_arena()
		await physics_frame
		assert(game.stage.get_children().any(func(child): return child.get_script()==preload("res://maps/Arenas.gd").MAPS[map_index]))
		var objectives = game.stage.objectives
		var panel = objectives.panel
		var machine = objectives.machines.filter(func(m): return not m.fake and m.kind == panel.LOCKS)[0]
		game.stage.player.position = machine.position+Vector3(0,0,1.5)
		var prior: float = game.round_state.time_left
		objectives.update_player(4)
		assert(not panel.active and machine.progress == 0)
		var key := InputEventKey.new()
		key.keycode = KEY_T
		key.pressed = true
		panel._input(key)
		objectives.update_player(1)
		assert(panel.active)
		key.keycode = KEY_SPACE
		for i in 35:
			panel.needle = panel.target
			panel._input(key)
		assert(objectives.repaired==1 and is_equal_approx(game.round_state.time_left,prior-12))
		print("PASS arena selection and playable generator ",map_index)
		game.stage.player.health.kill()
		assert(game.stage.find_children("*","RigidBody3D",true,false).size()>=5)
		assert(game.active and game.round_state==null)
		print("PASS death spawns articulated bodies ",map_index)
		await create_timer(3.1).timeout
		assert(not game.active)
	quit()
