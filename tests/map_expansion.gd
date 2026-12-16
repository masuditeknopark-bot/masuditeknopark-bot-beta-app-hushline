extends "res://tests/killer.gd"

const House := preload("res://maps/GlassHouse.gd")

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_arena()
	await advance(16)
	var stage = game.stage
	var player = stage.player
	var routes = stage.hunter.routes
	stage.hunter_brain.set_physics_process(false)
	stage.hunter.set_physics_process(false)
	for i in 180:
		if routes.route(player.position,Vector3(0,0,-40)).size()>1:
			break
		await physics_frame
	check(is_equal_approx(House.SIZE.x*House.SIZE.y,5.0*48.0*44.0),"playable footprint is five times larger")
	for goal in [Vector3(-49,0,-22),Vector3(55,0,10),Vector3(0,0,-40),Vector3(0,0,40)]:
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
	player.position = Vector3(57,.05,0)
	player.pivot.rotation.y = PI*.5
	Input.action_press("back")
	await advance(85)
	Input.action_release("back")
	check(player.position.x>58.0 and player.position.x<60.0,"outer east wall blocks player movement")
	for spawn in House.MULTIPLAYER_SPAWNS + House.PUBLIC_EXTRA_SPAWNS:
		var path: PackedVector3Array = routes.route(House.HUNTER_SPAWN,spawn)
		check(path.size()>1 and path[-1].distance_to(spawn)<1.2,"killer can reach multiplayer spawn %s" % spawn)
	quit(failures)
