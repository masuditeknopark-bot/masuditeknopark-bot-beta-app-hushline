extends "res://tests/phase1.gd"

func advance(frames: int):
	for i in frames:
		await physics_frame

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.practice_killer_override = 1
	await process_frame
	game.enter_arena()
	for ally in game.stage.allies:
		ally.ai_enabled = false
		ally.position = Vector3(50,0,34)
	await advance(12)
	game.stage.hunter_brain.set_physics_process(false)
	game.stage.hunter.set_physics_process(false)
	var p = game.stage.player
	var hud = game.stage.hud
	check(p.profile.resource_name == "Noob" and p.avatar.limbs.size()==4,"Noob loaded")
	var start: Vector3 = p.position
	touch(hud,1,hud.skill_center(),true)
	await advance(2)
	var copies := get_nodes_in_group("survivor_decoy")
	if not copies.is_empty():
		var copy = copies[0]
		check(copy.health.current==100 and copy.stamina.maximum==100
			and copy.stamina.current<100 and copy.bars.stamina_bar.scale.x<1,
			"Trick clone shows HP and spends stamina while running")
	check(copies.size()==2 and p.ability.casting == -1 and p.ability.timers[0]>15.4,
		"Trick immediately spawns two clones and starts 15.5 s cooldown")
	if copies.size()!=2:
		quit(failures)
		return
	check(copies[0].profile==p.profile and copies[1].profile==p.profile
		and not copies[0].is_in_group("survivor_target"),"clones look like Noob and cannot count as defeated players")
	var key := InputEventKey.new()
	key.keycode = KEY_Q
	key.pressed = true
	hud._input(key)
	await advance(45)
	check(get_nodes_in_group("survivor_decoy").size()==2 and hud.cooldown == 15,"cooldown blocks repeat Trick")
	check(p.position.distance_to(start)<.02 and copies[0].position.distance_to(start)>3
		and copies[1].position.distance_to(copies[0].position)>4,"two clones run independently in different directions")
	touch(hud,2,hud.fourth_center(),true)
	game.stage.hunter.position = Vector3(0,0,5)
	hud.stick = Vector2(0,-1)
	await advance(4)
	check(p.ability.hearing and game.stage.hunter.highlighted and absf(p.velocity.z+.72)<.01,
		"Hear marks a nearby killer and reduces movement to one fifth")
	game.stage.hunter.position = Vector3(0,0,-10)
	hud.stick = Vector2.ZERO
	await advance(4)
	check(not game.stage.hunter.highlighted,"Hear stops tracking targets beyond 20 m")
	key.keycode = KEY_R
	hud._input(key)
	await advance(2)
	check(not p.ability.hearing and p.ability.timers[3]==0,"Hear can immediately be cancelled from keyboard")
	await advance(298)
	check(get_nodes_in_group("survivor_decoy").size()==2,"clones remain for nearly six seconds")
	await advance(10)
	check(get_nodes_in_group("survivor_decoy").is_empty() and hud.cooldown>0,"clones expire after 5.999 seconds")
	await advance(570)
	check(hud.cooldown==0,"Trick ready after 15.5 seconds")
	key.keycode = KEY_Q
	hud._input(key)
	await advance(2)
	check(get_nodes_in_group("survivor_decoy").size()==2,"keyboard casts Trick again")
	game.round_state.finish()
	await process_frame
	game.enter_arena()
	await process_frame
	check(game.stage.hud.cooldown==0 and get_nodes_in_group("survivor_decoy").is_empty(),"reset on re-entry")
	quit(failures)
