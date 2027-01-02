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
	game.enter_arena()
	var stage = game.stage
	var player = stage.player
	var hud = stage.hud
	var targets := get_nodes_in_group("survivor_target")
	check(targets.size()==4 and hud.killer_labels.size()==6,"four targets and six controls")
	for target in targets:
		target.ai_enabled = false
		target.health.maximum = 100
		target.health.current = 100
	await advance(12)
	player.position = Vector3(0,.05,12)
	var first = targets[0]
	first.position = Vector3(.4,.05,10.6)
	await advance(6)
	touch(hud,1,hud.killer_center(0),true)
	await advance(1)
	check(player.casting==0 and is_equal_approx(player.windup_left,.1) and is_equal_approx(player.timers[0],2.0),"Tag starts with 0.1s windup and 2s cooldown")
	key(hud,KEY_3)
	await advance(5)
	check(first.health.current==100 and player.timers[2]==0,"Tag cannot hit early or start a second cast")
	await advance(1)
	check(first.health.current==74,"touch Tag deals 26 at 0.1 seconds")
	key(hud,KEY_1)
	await advance(110)
	check(first.health.current==74 and player.timers[0]>0,"Tag cooldown blocks repeat")
	await advance(4)
	key(hud,KEY_1)
	await advance(7)
	check(first.health.current==48,"Tag available after 2 seconds")
	await advance(115)
	key(hud,KEY_1)
	await advance(5)
	player.condition.stun(.5)
	await advance(32)
	check(player.casting==-1 and first.health.current==48 and player.timers[0]>0,"stun cancels windup and preserves cooldown")

	var hidden = targets[2]
	hidden.position = Vector3(-10,.05,-5)

	first.position = Vector3(4,0,12)
	key(hud,KEY_5)
	await advance(2)
	check(player.ricochet,"Swap mode key selects Ricochet")
	key(hud,KEY_5)
	await advance(2)
	check(not player.ricochet,"Swap mode key restores Phase")
	player.position = Vector3(0,0,-148)
	await advance(6)
	key(hud,KEY_3)
	await advance(30)
	check(player.recast_left>0 and player.dash_left==0,"Override stops at wall")
	await advance(95)
	# Start the stuck-path test flush against the wall after the bounce.
	player.move_and_collide(Vector3.FORWARD*1.0)
	var recovery := preload("res://gameplay/RouteRecovery.gd").new()
	var path := PackedVector3Array([Vector3(0,0,-154)])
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
	player.perform_skill(1,Vector3.LEFT)
	await advance(18)
	# Projectile persists after the hit; isolate the delivery test.
	check(hidden.health.current==85,"Phase crosses solid cover")
	for node in get_nodes_in_group("network_effect"):
		if node.get_meta("effect") == "corrupt": node.queue_free()
	hidden.health.current = 100
	hidden.reveal_left = 0
	touch(hud,2,hud.killer_center(3),true)
	await advance(1)
	check(player.casting==3 and is_equal_approx(player.windup_left,1.5) and hud.killer_cd[3]==50,"Pizza Delivery starts a 1.5s windup and 50s cooldown")
	await advance(89)
	check(get_nodes_in_group("network_effect").is_empty(),"Pizza Delivery waits the entire windup")
	await advance(1)
	var couriers := get_nodes_in_group("network_effect")
	check(couriers.size()==2 and couriers[0].position.z>player.position.z+.9 and couriers[1].position.z<player.position.z-.9,"Pizza Delivery summons a minion on each side relative to aim")

	check(couriers.size()==2 and couriers.all(func(courier): return is_equal_approx(courier.pace,3.92)),
		"couriers begin with 14 studs per second")

	var started := 0
	for i in 700:
		if hidden.health.burn_ticks>0:
			started = i
			break
		await physics_frame
	check(started>20 and hidden.health.current in [85,70] and hidden.health.burn_ticks==3 and hidden.health.burn_amount==2,"minion routes around cover, deals 15 damage and applies burn I")
	await advance(440)
	check(hidden.health.current<=64 and hidden.health.burn_ticks==0,"both minions attack and burn expires without stacking")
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
	hidden.reveal_left = 0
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
	check(not is_instance_valid(clone) and hidden.health.current<=64 and player.timers[0]>0,"real AI Tag destroys a close decoy and starts cooldown")
	game.round_state.time_left = 10
	hidden.health.damage(100)
	var duration := 89.0
	if targets[3].profile.resource_name == "Caretaker":
		duration = load("res://audio/lms_caretaker.mp3").get_length()
	var seconds := ceili(duration)
	check(is_equal_approx(game.round_state.time_left,duration) and stage.survival_hud.timer.text=="%02d:%02d" % [seconds/60,seconds%60],"final survivor sets LMS timer for their theme")
	await advance(66)
	check(game.round_state.time_left<duration-1,"LMS clock keeps counting down")
	targets[3].health.damage(100)
	await process_frame
	check(game.status.text=="The Killer wins" and not game.play.disabled,"practice ends immediately once every target is caught")
	check(game.stage.profile.resource_name=="c00lkidd" and get_nodes_in_group("survivor_target").is_empty(),"return keeps role selection and cleans encounter")
	quit(failures)
