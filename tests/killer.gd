extends "res://tests/phase1.gd"

const Combat := preload("res://systems/CombatSystem.gd")

func advance(frames: int):
	for i in frames:
		await physics_frame

func key(hud, code: Key):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	hud._input(event)

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.role.pressed.emit()
	check(game.stage.profile.resource_name == "Bara","select Bara")
	game.play.pressed.emit()
	await advance(12)
	var stage = game.stage
	var player = stage.player
	var hud = stage.hud
	var targets := get_nodes_in_group("survivor_target")
	check(targets.size()==4 and hud.killer_labels.size()==4,"four targets and four controls")
	for target in targets:
		target.ai_enabled = false
	var first = targets[0]
	touch(hud,1,hud.killer_center(0),true)
	await advance(12)
	check(first.health.current==75,"touch Tag deals 25 damage")
	key(hud,KEY_1)
	await advance(12)
	check(first.health.current==75,"Tag cooldown blocks repeat")
	await advance(39)
	key(hud,KEY_1)
	await advance(15)
	check(first.health.current==50,"Tag available at 0.99 seconds")

	var hidden = targets[2]
	key(hud,KEY_4)
	await advance(2)
	check(hidden.reveal_left>8.9 and hidden.badge.no_depth_test
		and hidden.meshes[0].material_overlay!=null,"Sinyal reveals through cover")
	await advance(535)
	check(hidden.reveal_left>0,"highlight stays for nearly nine seconds")
	await advance(10)
	check(hidden.reveal_left==0 and not hidden.badge.no_depth_test
		and hidden.meshes[0].material_overlay==null,"highlight expires")

	key(hud,KEY_2)
	await advance(2)
	check(abs(player.velocity.z+39.6)<.01 and hud.killer_cd[1]==15,"Overdrive uses six times run speed")
	await advance(18)
	check(abs(player.position.z-2.1)<.08,"Overdrive moves for 0.25 seconds")
	player.position = Vector3(0,0,12)
	first.position = Vector3(0,0,9)
	await advance(6)
	player.timers[1] = 0
	key(hud,KEY_2)
	await advance(30)
	check(first.health.current==10,"Overdrive deals 40 damage once per target")
	player.position = Vector3(0,0,-42)
	await advance(6)
	player.timers[1] = 0
	key(hud,KEY_2)
	await advance(30)
	check(player.position.z>-44 and player.position.z<-43 and player.dash_left==0,"Overdrive stops at wall")

	var time_before: float = game.round_state.time_left
	targets[0].health.damage(100)
	check(is_equal_approx(game.round_state.time_left,time_before+35),"one training elimination adds 35 seconds")
	var shown: String = stage.survival_hud.timer.text
	targets[0].health.damage(100)
	check(is_equal_approx(game.round_state.time_left,time_before+35),"a defeated target cannot add time again")
	targets[1].health.damage(100)
	check(is_equal_approx(game.round_state.time_left,time_before+70)
		and stage.survival_hud.timer.text!=shown,"two eliminations stack and update the arena timer")
	hidden.position = Vector3(-6.65,0,-7.5)
	player.position = Vector3(-4.6,0,-7.5)
	player.pivot.rotation.y = PI*.5
	await advance(6)
	key(hud,KEY_1)
	await advance(18)
	check(hidden.health.current==100,"Tag cannot hit through a wall")
	hidden.position = Vector3(-8,0,-7.5)
	player.position = Vector3(-4.6,0,-7.5)
	await advance(6)
	check(not Combat.clear_path(player.get_world_3d(),player.position,hidden.position),"courier target starts behind wall")
	touch(hud,2,hud.killer_center(2),true)
	await advance(2)
	var couriers := 0
	for child in stage.get_children():
		if child.get_script() == preload("res://gameplay/Courier.gd"):
			couriers += 1
	check(couriers==2,"Kurir Bara summons two bots")
	var started := 0
	for i in 700:
		if hidden.health.burn_ticks>0:
			started = i
			break
		await physics_frame
	check(started>20 and hidden.health.current==95 and hidden.health.burn_ticks==7,"bot routes around cover, attacks and starts seven burn ticks")
	await advance(440)
	check(hidden.health.current==69 and hidden.health.burn_ticks==0,"both attacks hit and burn expires without stacking")
	check(targets[3].health.current==100,"couriers choose the nearer reachable survivor")
	hidden.health.damage(100)
	targets[3].health.damage(100)
	await process_frame
	check(game.status.text=="Semua Target Tertangkap" and not game.play.disabled,"practice ends immediately once every target is caught")
	check(game.stage.profile.resource_name=="Bara" and get_nodes_in_group("survivor_target").is_empty(),"return keeps role selection and cleans encounter")
	quit(failures)
