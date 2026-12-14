extends "res://tests/phase1.gd"

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.practice_killer_override = 1
	await process_frame
	game.enter_arena()
	for i in 12:
		await physics_frame
	game.stage.hunter_brain.set_physics_process(false)
	game.stage.hunter.set_physics_process(false)
	var p = game.stage.player
	var hud = game.stage.hud
	check(p.profile.resource_name == "Dummy" and p.avatar.limbs.size()==4,"Dummy loaded")
	var start = p.position
	touch(hud,1,hud.skill_center(),true)
	for i in 22:
		await physics_frame
	check(abs(start.z-p.position.z-4.2)<.05,"touch dash distance")
	var copy = p.ability.decoy
	check(is_instance_valid(copy) and copy.position.distance_to(start)<.01,"decoy at origin")
	var key := InputEventKey.new()
	key.keycode = KEY_Q
	key.pressed = true
	hud._input(key)
	for i in 10:
		await physics_frame
	check(p.ability.decoy == copy and hud.cooldown == 12,"cooldown prevents recast")
	for i in 215:
		await physics_frame
	check(not is_instance_valid(copy) and hud.cooldown>0,"decoy expires")
	for i in 482:
		await physics_frame
	check(hud.cooldown==0,"ready again")
	p.position = Vector3(0,0,-20)
	hud._input(key)
	for i in 25:
		await physics_frame
	check(p.position.z < -21 and p.position.z > -22 and hud.cooldown>0,"keyboard dash blocked by wall")
	game.round_state.time_left = .01
	await physics_frame
	await process_frame
	game.enter_arena()
	await process_frame
	check(game.stage.hud.cooldown==0 and not game.stage.player.ability.decoy,"reset on re-entry")
	quit(failures)
