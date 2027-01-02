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
	assert(game.Arenas.MAPS.size()==1)
	var arena=game.Arenas.MAPS[0].new()
	root.add_child(arena)
	await process_frame
	assert(arena.get_child(0).mesh.get_surface_count()==33)
	assert(arena.find_children("*","CollisionShape3D",true,false).any(func(c): return c.shape is ConcavePolygonShape3D))
	print("PASS High Render, manual overrides, Potato and New Glass Houses")
	quit()
