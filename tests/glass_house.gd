extends "res://tests/killer.gd"

func start_default(game):
	game.play.pressed.emit()
	var menu = game.get_children().filter(func(child): return child.get_script() == preload("res://UI/PracticeMenu.gd"))[0]
	check(menu.visible,"Practice opens the mode selector")
	menu.select(false)

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.practice_killer_override = 1
	await process_frame
	check(game.play.text=="Practice","lobby offers Practice")
	start_default(game)
	await advance(12)
	var stage = game.stage
	var player = stage.player
	var hunter = stage.hunter
	stage.hunter_brain.skills_enabled = false
	var hud = stage.survival_hud
	check(hud.timer.text=="03:25" and hud.hp.text=="HP  100 / 100","survival opens with 205 seconds and 100 HP")
	for i in 180:
		if hunter.routes.route(player.position,hunter.position).size()>1:
			break
		await physics_frame
	var route: PackedVector3Array = hunter.routes.route(Vector3(17,0,19),Vector3(17,2.1,7))
	check(not route.is_empty() and route[-1].y>1.8,"AI route reaches the deck by the south ramp")
	route = hunter.routes.route(Vector3(17,0,-6),Vector3(17,2.1,7))
	check(not route.is_empty() and route[-1].y>1.8,"AI route reaches the deck by the north ramp")
	stage.objectives.machines[0].progress = 2
	var initial: float = hunter.position.distance_to(player.position)
	await advance(210)
	check(hunter.position.distance_to(player.position)<initial-10,"c00lkidd pursues Noob from its spawn")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await process_frame
	check(game.active and game.stage==stage,"Escape cannot leave a live round")

	check(stage.allies.size()==3 and stage.remaining_targets==4
		and stage.allies.all(func(ally): return ally.brain.threat==hunter and ally.ai_enabled),
		"solo survivor joins a team with three active bots")
	var before: float = game.round_state.time_left
	stage.allies[0].health.kill()
	check(is_equal_approx(game.round_state.time_left,before+35),"solo ally elimination adds 35 seconds")
	stage.allies[1].health.kill()
	stage.allies[2].health.kill()
	check(game.round_state.time_left==89 and hud.timer.text=="01:29","solo enters LMS when only the player survives")
	check(is_equal_approx(game.round_state.lms_reveal_left,6.7) and game.round_state.banner("c00lkidd")=="last man standing!!","LMS starts the banner and 6.7 second reveal")
	var first_round = game.round_state
	hunter.position = player.position+Vector3(0,0,-4)
	for frame in 720:
		await physics_frame
		if not game.active:
			break
	check(game.menu.visible and not game.active and game.status.text=="The Killer wins","c00lkidd eliminates Noob and automatically returns to lobby")
	check(game.round_state==null and not is_instance_valid(first_round),"solo death clears the old round and timer")
	check(not game.play.disabled and not game.multiplayer_button.disabled,"solo death immediately unlocks both modes")
	check(game.play.text=="Practice","solo lobby has no waiting countdown")
	start_default(game)
	await advance(3)
	check(game.active and game.stage.survival_hud.timer.text=="03:25","immediate replay starts a fresh round")
	check(game.stage.objectives.machines.size()==5 and game.stage.objectives.machines.all(func(m): return m.progress == 0),"replay starts with five fresh generators")
	game.stage.player.health.kill()
	await advance(185)
	check(game.menu.visible and game.round_state==null and not game.play.disabled,"repeat solo deaths allow immediate replay")
	start_default(game)
	await advance(12)
	stage = game.stage
	player = stage.player
	hunter = stage.hunter
	hud = stage.survival_hud
	check(player.health.current==100 and game.round_state.time_left>88,"new round resets arena, timer and health")
	# Spawns are randomized. Keep the distraction within the 12 m detection radius.
	player.position = Vector3(0,.05,12)
	hunter.position = Vector3(0,0,16)
	stage.hunter_brain.refresh_left = 0
	stage.hunter_brain.skills_enabled = false
	key(stage.hud,KEY_Q)
	await advance(6)
	check(stage.hunter_brain.choose_target().is_in_group("survivor_decoy") and player.health.current==100,"a Trick clone diverts a live killer")

	stage.hunter_brain.set_physics_process(false)
	hunter.set_physics_process(false)
	player.position = Vector3(17,.04,19)
	player.pivot.rotation.y = 0
	await advance(8)
	Input.action_press("forward")
	await advance(173)
	Input.action_release("forward")
	check(player.position.z<12.1 and absf(player.position.y-2.1)<.09 and player.is_on_floor(),"player walks up to the elevated deck")
	check(hud.timer.text!="01:29" and not game.round_state.ended,"match clock counts down")
	game.round_state.time_left = .01
	await advance(3)
	check(game.status.text=="The Survivors wins" and game.menu.visible and not game.active and not game.play.disabled,"surviving the full timer returns to lobby and enables Play")
	game.role.pressed.emit()
	start_default(game)
	await advance(12)
	check(game.stage.remaining_targets==4 and game.stage.survival_hud.timer.text=="03:25","killer practice has a round timer")
	game.round_state.time_left = .01
	await advance(3)
	check(game.menu.visible and not game.active and game.status.text=="The Survivors wins","killer practice returns automatically when time runs out")
	quit(failures)
