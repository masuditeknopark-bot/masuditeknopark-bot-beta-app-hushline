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
	check(game.stage.profile.resource_name == "c00lkidd","select c00lkidd")
	game.play.pressed.emit()
	var stage = game.stage
	var player = stage.player
	var hud = stage.hud
	var targets := get_nodes_in_group("survivor_target")
	check(targets.size()==4 and hud.killer_labels.size()==4,"four targets and four controls")
	for target in targets:
		target.ai_enabled = false
		target.health.maximum = 100
		target.health.current = 100
	await advance(12)
	var first = targets[0]
	touch(hud,1,hud.killer_center(0),true)
	await advance(1)
	check(player.casting==0 and is_equal_approx(player.windup_left,.1) and is_equal_approx(player.timers[0],.9),"Tag starts with 0.1s windup and 0.9s cooldown")
	key(hud,KEY_3)
	await advance(5)
	check(first.health.current==100 and player.timers[2]==0,"Tag cannot hit early or start a second cast")
	await advance(1)
	check(first.health.current==80,"touch Tag deals 20 at 0.1 seconds")
	key(hud,KEY_1)
	await advance(47)
	check(first.health.current==80 and player.timers[0]>0,"Tag cooldown blocks repeat")
	key(hud,KEY_1)
	await advance(7)
	check(first.health.current==60,"Tag available at 0.9 seconds")
	await advance(48)
	key(hud,KEY_1)
	await advance(5)
	player.condition.stun(.5)
	await advance(32)
	check(player.casting==-1 and first.health.current==60 and player.timers[0]>0,"stun cancels windup and preserves cooldown")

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

	first.position = Vector3(4,0,12)
	key(hud,KEY_2)
	await advance(1)
	check(player.casting==1 and is_equal_approx(player.windup_left,1.0) and hud.killer_cd[1]==15,"Overdrive starts a 1s windup and 15s cooldown")
	await advance(59)
	check(absf(player.position.z-12)<.01 and player.dash_left==0,"Overdrive stays charged until release")
	await advance(2)
	check(absf(player.velocity.z+52.8)<.01,"Overdrive uses eight times run speed")
	await advance(32)
	check(absf(player.position.z+14.4)<.08,"Overdrive moves for 0.5 seconds")
	player.position = Vector3(0,0,12)
	first.position = Vector3(0,0,9)
	await advance(6)
	player.timers[1] = 0
	key(hud,KEY_2)
	await advance(91)
	check(first.health.current==25 and first.health.burn_ticks==5 and first.health.burn_amount==3,"Overdrive deals 35 once per target and applies burn III")
	await advance(302)
	check(first.health.current==10 and first.health.burn_ticks==0,"Overdrive burn deals three damage per second for five seconds")
	player.position = Vector3(0,0,-64)
	await advance(6)
	player.timers[1] = 0
	key(hud,KEY_2)
	await advance(91)
	check(player.position.z>-66 and player.position.z<-65 and player.dash_left==0,"Overdrive stops at wall")

	var recovery := preload("res://gameplay/RouteRecovery.gd").new()
	var path := PackedVector3Array([Vector3(0,0,-70)])
	for i in 54:
		var step := recovery.steer(player,Vector3.FORWARD,path,1.0/60.0)
		hud.stick = Vector2(step.x,step.z)
		await physics_frame
	check(absf(player.position.x)>.5 and path.is_empty(),"stalled chase sidesteps a wall and requests a new route")
	hud.stick = Vector2.ZERO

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
	await advance(30)
	check(hidden.health.current==100,"Tag cannot hit through a wall")
	hidden.position = Vector3(-8,0,-7.5)
	player.position = Vector3(-4.6,0,-7.5)
	await advance(6)
	check(not Combat.clear_path(player.get_world_3d(),player.position,hidden.position),"courier target starts behind wall")
	touch(hud,2,hud.killer_center(2),true)
	await advance(1)
	check(player.casting==2 and is_equal_approx(player.windup_left,1.5) and hud.killer_cd[2]==30,"Pizza Delivery starts a 1.5s windup and 30s cooldown")
	await advance(89)
	check(get_nodes_in_group("network_effect").is_empty(),"Pizza Delivery waits the entire windup")
	await advance(1)
	var couriers := get_nodes_in_group("network_effect")
	check(couriers.size()==2 and couriers[0].position.z>player.position.z+.9 and couriers[1].position.z<player.position.z-.9,"Pizza Delivery summons a minion on each side relative to aim")

	check(couriers.size()==2 and couriers.all(func(courier): return is_equal_approx(courier.pace,9.0)),
		"couriers pursue at twice their previous pace")

	var started := 0
	for i in 700:
		if hidden.health.burn_ticks>0:
			started = i
			break
		await physics_frame
	check(started>20 and hidden.health.current==95 and hidden.health.burn_ticks==5 and hidden.health.burn_amount==2,"minion routes around cover, deals five damage and applies burn II")
	await advance(440)
	check(hidden.health.current==80 and hidden.health.burn_ticks==0,"both minions attack and burn expires without stacking")
	check(targets[3].health.current==100,"couriers choose the nearer reachable survivor")
	player.position = Vector3(0,0,12)
	hidden.position = Vector3(0,0,8)
	await advance(6)
	var brain := preload("res://gameplay/KillerBrain.gd").new()
	brain.actor = player
	brain.routes = player.routes
	brain.skills_enabled = false
	stage.add_child(brain)
	check(brain.choose_target()==hidden,"killer AI chooses a live survivor from the entire roster")
	hidden.condition.invisible_left = 1.0
	check(brain.choose_target()==targets[3],"killer AI switches away from a cloaked survivor")
	hidden.condition.invisible_left = 0
	player.condition.blind(.6)
	check(brain.choose_target()==null,"blindness disables AI targeting")
	var clone := preload("res://gameplay/Clone.gd").new()
	clone.profile = preload("res://characters/survivors/dummy.tres")
	clone.heading = Vector3.FORWARD
	clone.position = Vector3(0,0,10.5)
	stage.add_child(clone)
	clone.set_physics_process(false)
	await advance(30)
	check(player.casting==-1 and player.position.z>11.9,"blind killer does not track a moving target or attack")
	await advance(42)
	check(not is_instance_valid(clone) and hidden.health.current==80 and player.timers[0]>0,"real AI Tag destroys a close decoy and starts cooldown")
	game.round_state.time_left = 10
	hidden.health.damage(100)
	check(game.round_state.time_left==89 and stage.survival_hud.timer.text=="01:29","final survivor sets LMS timer once, even below 89s")
	await advance(66)
	check(game.round_state.time_left<88,"LMS clock keeps counting down")
	targets[3].health.damage(100)
	await process_frame
	check(game.status.text=="Semua Target Tertangkap" and not game.play.disabled,"practice ends immediately once every target is caught")
	check(game.stage.profile.resource_name=="c00lkidd" and get_nodes_in_group("survivor_target").is_empty(),"return keeps role selection and cleans encounter")
	quit(failures)
