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
	key(hud,KEY_6)
	await advance(2)
	check(targets.all(func(target): return target.reveal_left>8.9) and hud.killer_labels[5]=="UNSTABLE EYE","Unstable Eye reveals survivors from the sixth skill slot")
	var first = targets[0]
	player.position = Vector3(0,.05,12)
	first.position = Vector3(.85,.05,10.2)
	var initial: Vector3 = first.position
	check(player.profile.resource_name=="1x1x1x1" and player.avatar.limbs.size()==4,"1x1x1x1 loads its original model and controls")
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
	var received: Array[Vector2] = []
	first.condition.glitch.connect(func(duration,coverage): received.append(Vector2(duration,coverage)))
	await advance(5)
	hud.stick = Vector2(1,0)
	touch(hud,1,hud.killer_center(0),true)
	await advance(2)
	check(is_equal_approx(player.velocity.x,3.85/1.5),"killer windup divides speed by 1.5")
	hud.stick = Vector2.ZERO
	await advance(57)
	check(first.health.current==100 and player.casting==0,"Slash waits one second")
	await advance(4)
	check(first.health.current==75 and hud.glitch_samples.is_empty(),"Slash deals 25 without glitch on killer")
	check(received.size()==1 and received[0].is_equal_approx(Vector2(.1,.5)),"victim glitch lasts 0.1s")
	key(hud,KEY_1)
	await advance(2)
	check(player.casting==-1 and player.timers[0]>0,"Slash respects cooldown")
	await advance(10)
	check(player.timers[0]==0,"Slash available again at 1.2 seconds")
	player.position = Vector3(0,0,12)
	first.position = Vector3(-1,0,-32)
	var second = targets[1]
	second.position = Vector3(4.9,0,-22)
	targets[2].position = Vector3(-5.1,0,-5)
	targets[3].position = Vector3(0,0,19)
	key(hud,KEY_2)
	await advance(120)
	check(player.casting==1 and is_equal_approx(player.windups[1],1.999) and get_nodes_in_group("network_effect").is_empty(),"Mass Infection waits 1.999 s")
	await advance(6)
	check(player.timers[1]>15.8 and first.health.current==75,"18 second cooldown and no hit before wave arrives")
	await advance(150)
	check(first.health.current==40 and second.health.current==65,"wave travels through pavilions more than 40m away within the 4.6 m radius")
	check(targets[2].health.current==100 and targets[3].health.current==100,"wave excludes targets outside width and behind caster")
	first.position = Vector3(-4,0,-7)
	player.position = Vector3(-34,0,-7)
	player.pivot.rotation.y = -PI*.5
	second.position = Vector3(-21,0,-2)
	targets[2].position = Vector3(-23,0,3.6)
	key(hud,KEY_3)
	await advance(58)
	check(second.health.current==65 and player.casting==2,"Entaglement waits one second")
	await advance(6)
	check(second.health.current==55 and second.position.x < -29 and player.timers[2]>13.9,"10 m radius Entanglement pulls nearest two thirds")
	player.timers[2] = 0
	second.position = Vector3(0,0,30)
	first.position = Vector3(8,0,-7)
	await advance(3)
	key(hud,KEY_3)
	await advance(65)
	check(first.health.current==30 and absf(first.position.x+20)<.1,"pull crosses walls and exceeds old range")
	player.pivot.rotation.y = 0
	for z in [13,3,-5,-13]:
		player.position = Vector3(0,0,z)
		await advance(6)
		key(hud,KEY_4)
		await advance(2)
		check(player.timers[3]>2.94 and absf(player.position.z-z)<.1,"placing portal starts 3s CD without teleport")
		await advance(181)
	player.position = Vector3(0,0,-20)
	await advance(7)
	key(hud,KEY_4)
	await advance(1000)
	check(player.live_portal_count()==4 and player.timers[3]==0,"four permanent portals, fifth rejected")
	player.position = Vector3(0,0,13)
	await advance(3)
	var arrival: Vector3 = player.position
	check(roundi(arrival.z) in [3,-5,-13],"walk into Portal4 to reach another portal")
	await advance(45)
	check(player.position.distance_to(arrival)<.1,"no automatic bounce")
	key(hud,KEY_1)
	await advance(65)
	check(player.live_portal_count()==3,"Slash destroys portal")
	player.position = Vector3(4,0,12)
	first.position = Vector3(0,0,10)
	second.position = Vector3(0,0,6)
	targets[3].position = Vector3(0,0,35)
	await advance(12)
	key(hud,KEY_5)
	await advance(2)
	check(get_nodes_in_group("entity_minion").is_empty(),"no revival before a death")
	first.health.kill()
	touch(hud,5,hud.killer_center(4),true)
	await advance(2)
	var undead := get_nodes_in_group("entity_minion")
	check(undead.size()==1 and player.remains.is_empty() and player.timers[4]==0,"one death gives exactly one Entity4 without cooldown")
	var zombie = undead[0]
	check(zombie.health.current==40 and not zombie.is_in_group("survivor_target"),"zombie has 40 HP and no survivor slot")
	key(hud,KEY_5)
	await advance(52)
	check(second.health.current==45 and get_nodes_in_group("entity_minion").size()==1,"zombie chases and deals 10, no duplicate revival")
	second.position = Vector3(40,0,0)
	await advance(20)
	check(zombie.target==null and zombie.velocity.length()<.1,"zombie stops after survivor escapes")
	player.position = zombie.position+Vector3(0,0,1.8)
	await advance(3)
	key(hud,KEY_1)
	await advance(75)
	check(zombie.health.current==15 and player.condition.haste_left==0,"first Slash damages zombie")
	key(hud,KEY_1)
	await advance(63)
	check(not is_instance_valid(zombie) and player.condition.haste_left>4.9 and is_equal_approx(player.condition.speed_factor(),1.5),"sacrifice grants five seconds of Speed II")
	await advance(305)
	check(player.condition.haste_left==0 and stage.remaining_targets==3,"sacrifice buff expires without counting another elimination")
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
	check(stage.hunter_brain.choose_target() in stage.allies,"killer AI switches to an ally when Noob is cloaked")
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
