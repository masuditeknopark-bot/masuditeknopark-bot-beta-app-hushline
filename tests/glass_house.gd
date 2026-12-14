extends "res://tests/killer.gd"

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.practice_killer_override = 1
	await process_frame
	check(game.play.text=="Mulai Bertahan Hidup","lobby presents survival as the primary mode")
	game.play.pressed.emit()
	await advance(12)
	var stage = game.stage
	var player = stage.player
	var hunter = stage.hunter
	stage.hunter_brain.skills_enabled = false
	var hud = stage.survival_hud
	check(hud.timer.text=="03:25" and hud.hp.text=="HP  100 / 100","survival opens with 205 seconds and 100 HP")
	var route: PackedVector3Array = hunter.routes.route(Vector3(17,0,19),Vector3(17,2.1,7))
	check(not route.is_empty() and route[-1].y>1.8,"AI route reaches the deck by the south ramp")
	route = hunter.routes.route(Vector3(17,0,-6),Vector3(17,2.1,7))
	check(not route.is_empty() and route[-1].y>1.8,"AI route reaches the deck by the north ramp")
	var initial: float = hunter.position.distance_to(player.position)
	await advance(210)
	check(hunter.position.distance_to(player.position)<initial-10,"Bara pursues Dummy from its spawn")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await process_frame
	check(game.active and game.stage==stage,"Escape cannot leave a live round")

	var before_death: float = game.round_state.time_left
	await advance(410)
	check(game.menu.visible and not game.active and game.status.text=="Kamu Tertangkap","Bara eliminates Dummy and automatically returns to lobby")
	check(game.round_state.time_left>0 and game.play.disabled,"the original round continues and locks Play after death")
	var expected_remaining := before_death+35.0-410.0/60.0
	check(absf(game.round_state.time_left-expected_remaining)<.05,"Dummy elimination adds 35 seconds to the same round")
	var wait_text: String = game.play.text
	game.play.pressed.emit()
	game.role.pressed.emit()
	game.play.pressed.emit()
	await advance(120)
	check(game.menu.visible and game.play.disabled and game.stage.profile.resource_name=="Bara","switching roles cannot bypass the lock")
	check(game.play.text!=wait_text and game.play.text.begins_with("Ronde Berakhir Dalam"),"remaining seconds count down in the lobby")

	await advance(ceili(game.round_state.time_left*60)+3)
	check(game.menu.visible and not game.play.disabled and game.round_state==null,"Play unlocks when the original round ends")
	for i in 3:
		game.role.pressed.emit()
	game.play.pressed.emit()
	await advance(12)
	stage = game.stage
	player = stage.player
	hunter = stage.hunter
	hud = stage.survival_hud
	check(player.health.current==100 and game.round_state.time_left>204,"new round resets arena, timer and health")
	hunter.position = Vector3(0,0,16)
	stage.hunter_brain.refresh_left = 0
	stage.hunter_brain.skills_enabled = false
	key(stage.hud,KEY_Q)
	await advance(80)
	check(not is_instance_valid(player.ability.decoy) and player.health.current==100,"Dummy's decoy diverts a live hunter attack")

	stage.hunter_brain.set_physics_process(false)
	hunter.set_physics_process(false)
	player.position = Vector3(17,.04,19)
	player.pivot.rotation.y = 0
	await advance(8)
	Input.action_press("forward")
	await advance(173)
	Input.action_release("forward")
	check(player.position.z<12.1 and absf(player.position.y-2.1)<.09 and player.is_on_floor(),"player walks up to the elevated deck")
	check(hud.timer.text!="03:25" and not game.round_state.ended,"match clock counts down")
	await advance(ceili(game.round_state.time_left*60)+3)
	check(game.status.text=="Kamu Selamat" and game.menu.visible and not game.active and not game.play.disabled,"surviving the full timer returns to lobby and enables Play")
	game.role.pressed.emit()
	game.play.pressed.emit()
	await advance(12)
	check(game.stage.remaining_targets==4 and game.stage.survival_hud.timer.text=="03:25","killer practice has a round timer")
	game.round_state.time_left = .01
	await advance(3)
	check(game.menu.visible and not game.active and game.status.text=="Waktu Latihan Habis","killer practice returns automatically when time runs out")
	quit(failures)
