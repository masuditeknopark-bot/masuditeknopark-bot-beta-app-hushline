extends "res://tests/killer.gd"

const House := preload("res://maps/GlassHouse.gd")

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_arena()
	await advance(16)
	var stage = game.stage
	for child in stage.get_children():
		if child is House:
			check(child.tower_lights.size()==46,"Glass House has 46 light towers")
			var active = child.tower_lights.filter(func(light): return light.visible).size()
			check(active>0 and active<8,"nearby towers light the spawn without enabling distant lights")
	var player = stage.player
	var routes = stage.hunter.routes
	stage.hunter_brain.set_physics_process(false)
	stage.hunter.set_physics_process(false)
	for i in 180:
		if routes.route(player.position,Vector3(0,0,-40)).size()>1:
			break
		await physics_frame
	check(is_equal_approx(House.SIZE.x*House.SIZE.y,5.0*160.0*132.0),"playable footprint is five times larger")
	for goal in [Vector3(140,0,108),Vector3(-140,0,-108),Vector3(-49,0,-22),Vector3(55,0,10),Vector3(0,0,-40),Vector3(0,0,40), Vector3(-28,0,-53), Vector3(29,0,56),
		Vector3(-74,0,12), Vector3(74,0,-13)]:
		var path: PackedVector3Array = routes.route(player.position,goal)
		check(path.size()>1 and path[-1].distance_to(goal)<1.2,"navigation reaches %s" % goal)
	for origin in [Vector3(48,0,22),Vector3(48,0,41.8)]:
		var path: PackedVector3Array = routes.route(origin,Vector3(48,2.1,32))
		check(path.size()>1 and path[-1].y>1.9,"loading deck connects by ramp from %s" % origin)
	player.position = Vector3(48,.05,21.3)
	Input.action_press("back")
	await advance(155)
	Input.action_release("back")
	check(player.position.z>28 and absf(player.position.y-2.1)<.09 and player.is_on_floor(),"new loading deck ramp is physically walkable")
	player.position = Vector3(0,0,-20)
	Input.action_press("forward")
	await advance(155)
	Input.action_release("forward")
	check(player.position.z<-27 and player.is_on_floor(),"walk from old boundary into north sector")
	player.position = Vector3(173,.05,0)
	player.pivot.rotation.y = PI*.5
	Input.action_press("back")
	await advance(85)
	Input.action_release("back")
	check(player.position.x>174.0 and player.position.x<176.0,"outer east wall blocks player movement")
	var cover_start := Vector3(15,0,-45)
	var cover_end := Vector3(15,0,-51)
	check(not Combat.clear_path(player.get_world_3d(),cover_start,cover_end),"north barrier blocks a direct line")
	var detour: PackedVector3Array = routes.route(cover_start,cover_end)
	check(detour.size()>2 and detour[-1].distance_to(cover_end)<1.2,"bots can detour around the north barrier")
	for spawn in House.MULTIPLAYER_SPAWNS + House.PUBLIC_EXTRA_SPAWNS:
		var path: PackedVector3Array = routes.route(House.HUNTER_SPAWN,spawn)
		check(path.size()>1 and path[-1].distance_to(spawn)<1.2,"killer can reach multiplayer spawn %s" % spawn)
	quit(failures)
