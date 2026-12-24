extends SceneTree
const Prefs := preload("res://systems/GameSettings.gd")

func _initialize():
	run.call_deferred()

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.quality_level = 1
	Prefs.data.merge({"high_render":1,"resolution_percent":80,"potato":false,"fps_show":true,"higher_shadows":-1},true)
	game.apply_settings()
	await process_frame
	assert(game.environment.glow_enabled and game.sun.shadow_enabled)
	assert(game.environment.sky and game.environment.sky.radiance_size == Sky.RADIANCE_SIZE_512)
	assert(is_equal_approx(root.scaling_3d_scale,.8))
	assert(game.fps_readout.visible)
	Prefs.data.higher_shadows = 0
	game.apply_settings()
	assert(not game.sun.shadow_enabled)
	Prefs.data.potato = true
	game.apply_settings()
	assert(game.environment.sky == null and not game.environment.glow_enabled)
	for script in game.Arenas.MAPS:
		var arena = script.new()
		root.add_child(arena)
		if DisplayServer.get_name()=="headless":
			preload("res://maps/StaticBatches.gd").build(arena)
		await process_frame
		assert(arena.get_children().any(func(node): return node is MultiMeshInstance3D))
		var merged := 0
		for item in arena.get_children():
			if item is MultiMeshInstance3D and item.multimesh:
				assert(not item.multimesh.use_colors)
			if item is MeshInstance3D and item.mesh is ArrayMesh and item.material_override is StandardMaterial3D and item.material_override.vertex_color_use_as_albedo:
				var arrays = item.mesh.surface_get_arrays(0)
				assert(arrays[Mesh.ARRAY_COLOR].size() == arrays[Mesh.ARRAY_VERTEX].size())
				for tint in arrays[Mesh.ARRAY_COLOR]:
					assert(tint.v > 0 and tint.a > 0)
				merged += 1
		assert(merged > 0)
		arena.queue_free()
		await process_frame
	print("PASS High Render, manual overrides, Potato and three maps")
	quit()
