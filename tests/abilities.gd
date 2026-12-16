extends "res://tests/killer.gd"

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.role.pressed.emit()
	game.role.pressed.emit()
	game.play.pressed.emit()
	for actor in get_nodes_in_group("survivor_target"):
		actor.ability.timers.fill(5.0)
	await advance(12)
	var stage = game.stage
	var player = stage.player
	var hud = stage.hud
	var targets := get_nodes_in_group("survivor_target")
	var first = targets[0]
	var initial: Vector3 = first.position
	check(player.profile.resource_name=="4Dimensional" and player.avatar.limbs.size()==4,"4Dimensional loads its original model and controls")
	await advance(50)
	check(first.brain.running and first.position.distance_to(initial)>2.0
		and first.position.distance_to(player.position)>initial.distance_to(player.position),
		"training survivor runs away from a nearby killer")
	for target in targets:
		target.ai_enabled = false
		target.health.maximum = 100
		target.health.current = 100

	player.position = Vector3(0,0,12)
	first.position = Vector3(0,0,10)
	var slash_effect := Vector2.ZERO
	var received: Array[Vector2] = []
	first.condition.glitch.connect(func(duration,coverage): received.append(Vector2(duration,coverage)))
	await advance(5)
	touch(hud,1,hud.killer_center(0),true)
	await advance(10)
	check(first.health.current==74 and hud.glitch_samples.size()==1,"Slash deals 26 and triggers green effect")
	if not received.is_empty():
		slash_effect = received[-1]
	check(slash_effect.is_equal_approx(Vector2(.09,.5)),"Slash glitch covers 50 percent for 0.09 seconds")
	key(hud,KEY_1)
	await advance(12)
	check(first.health.current==74 and player.timers[0]>.8,"Slash cooldown prevents repeat hits")
	await advance(52)
	check(player.timers[0]==0 and hud.glitch_samples.is_empty(),"short glitch and 1.2-second cooldown expire")

	var second = targets[1]
	first.position = Vector3(2.65,0,4)
	second.position = Vector3(-1.35,0,2)
	key(hud,KEY_2)
	await advance(45)
	check(first.health.current==39 and second.health.current==65,"Mass Infection hits multiple survivors once for 35 each")
	check(received[-1].is_equal_approx(Vector2(3,.75)) and player.timers[1]>13.1,"Mass Infection covers 75 percent for three seconds with 14-second cooldown")
	var hidden = targets[2]
	hidden.position = Vector3(-6.65,0,-7.5)
	player.position = Vector3(-4.6,0,-7.5)
	player.pivot.rotation.y = PI*.5
	player.timers[1] = 0
	await advance(6)
	key(hud,KEY_2)
	await advance(30)
	check(hidden.health.current==100,"solid glass blocks Mass Infection")

	player.position = Vector3(0,0,12)
	player.pivot.rotation.y = 0
	first.position = Vector3(0,0,6)
	await advance(5)
	key(hud,KEY_3)
	await advance(3)
	check(first.health.current==29 and absf(first.position.z-8)<.08,"Entaglement pulls one third of the gap and deals 10")
	check(first.condition.slow_left>1.93 and player.condition.slow_left>.42 and player.timers[2]>11.9,
		"Entaglement slows survivor and killer and has a 12-second cooldown")
	await advance(31)
	check(player.condition.slow_left==0 and first.condition.slow_left>1.3,"killer slow clears before survivor slow")
	await advance(89)
	check(first.condition.slow_left==0,"survivor slow clears after two seconds")

	for location in [Vector3(0,0,13),Vector3(0,0,3),Vector3(0,0,-5),Vector3(0,0,-13)]:
		player.position = location
		await advance(7)
		key(hud,KEY_4)
		await advance(23)
	check(player.portals.size()==4 and player.portals[-1].lifetime>14.9,"FourthDimensional places four portals with 15.5-second lifetime")
	player.position = Vector3(0,0,-18)
	await advance(7)
	key(hud,KEY_4)
	await advance(4)
	check(player.portals.size()==4,"fifth portal is rejected")
	player.position = Vector3(0,0,13)
	await advance(7)
	key(hud,KEY_4)
	await advance(4)
	check(player.position.distance_to(Vector3(0,0,3))<.15,"use portal again nearby to teleport to the next portal")
	await advance(940)
	check(get_nodes_in_group("network_effect").all(func(node): return node.get_meta("effect")!="portal"),"portals expire independently")

	game.round_state.finish()
	await process_frame
	while game.selection != 0:
		game.role.pressed.emit()
	game.play.pressed.emit()
	await advance(12)
	stage = game.stage
	player = stage.player
	var hunter = stage.hunter
	stage.hunter_brain.set_physics_process(false)
	hunter.set_physics_process(false)
	touch(stage.hud,2,stage.hud.ghost_center(),true)
	await advance(185)
	check(not player.condition.is_invisible() and player.ability.casting==1, "Ghostburger waits for the 3.11 s windup")
	await advance(5)
	check(player.condition.is_invisible() and player.avatar.visible and player.ability.cooldowns()[1]>22.7,
		"Ghostburger touchscreen activates partial invisibility on a 25.99 s cooldown")
	check(is_equal_approx(player.meshes[0].material_override.albedo_color.a,.25),"Compatibility materials retain 25% opacity")
	check(stage.hunter_brain.choose_target()==null,"killer AI loses track of a cloaked Noob")
	await advance(600)
	check(not player.condition.is_invisible() and player.meshes[0].material_override.albedo_color.a==1 and player.ability.cooldowns()[1]>12.7,
		"Ghostburger expires after ten seconds while cooldown continues")
	key(stage.hud,KEY_G)
	await advance(2)
	check(player.ability.casting==-1,"Ghostburger cannot be recast during cooldown")
	await advance(772)
	key(stage.hud,KEY_G)
	await advance(190)
	check(player.condition.is_invisible(),"Ghostburger can be used again after cooldown")
	quit(failures)
