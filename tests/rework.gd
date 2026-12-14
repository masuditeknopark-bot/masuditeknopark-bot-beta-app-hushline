extends "res://tests/killer.gd"

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.practice_killer_override = 1
	await process_frame
	for i in 3:
		game.role.pressed.emit()
	game.play.pressed.emit()
	await advance(12)
	var stage = game.stage
	var sword = stage.player
	var killer = stage.hunter
	check(sword.profile.resource_name=="SwordmasterDummy","select new survivor")
	stage.hunter_brain.set_physics_process(false)
	sword.position = Vector3(0,0,12)
	killer.position = Vector3(0,0,10.25)
	await advance(4)
	sword.health.damage(30)
	key(stage.hud,KEY_Q)
	await advance(2)
	check(killer.condition.stun_left>5.63 and sword.health.current>=75 and sword.health.current<=80,"Slash stuns 5.7 s and heals 5–10")
	check(sword.ability.remaining>19.9,"Slash starts 20 s cooldown")
	killer.controls.stick = Vector2(0,-1)
	killer.controls.killer_requests.append(0)
	var before: Vector3 = killer.position
	await advance(22)
	check(killer.position.distance_to(before)<.08 and killer.timers[0]==0,"stun blocks killer movement and skills")
	killer.controls.stick = Vector2.ZERO
	killer.condition.stun_left = 0.0
	killer.position = Vector3(0,0,8.9)
	sword.position = Vector3(0,0,12)
	await advance(5)
	key(stage.hud,KEY_G)
	await advance(2)
	check(is_equal_approx(absf(sword.velocity.z),25.2),"Stab dashes at four times sprint speed")
	await advance(16)
	check(killer.condition.stun_left>7.8 and sword.condition.slow_left==0 and sword.ability.ghost_remaining>19.7,"Stab hits with 8 s stun and 20.1 s cooldown")
	sword.position = Vector3(0,0,13)
	killer.position = Vector3(14,0,5)
	sword.ability.ghost_remaining = 0
	await advance(4)
	key(stage.hud,KEY_G)
	await advance(22)
	check(sword.condition.slow_left>4.8 and is_equal_approx(sword.condition.speed_factor(),.5),"missed Stab slows movement by half for five seconds")
	await advance(302)
	check(sword.condition.slow_left==0,"miss penalty expires")
	key(stage.hud,KEY_V)
	sword.pivot.rotation.y = 1.0
	await advance(12)
	check(stage.hud.shiftlock and sword.boom.position.x>.6 and is_equal_approx(sword.avatar.rotation.y,1.0+PI),"shift lock offsets camera and faces aim without moving")
	var gauge := preload("res://systems/Stamina.gd").new()
	for i in 255:
		gauge.step(1.0/60.0,true,false)
	check(gauge.exhausted and gauge.current<.01 and not gauge.step(.1,true,false),"sprint stops when stamina runs out")
	for i in 140:
		gauge.step(1.0/60.0,false,false)
	check(gauge.current>=25 and gauge.step(.016,true,false),"stamina recovers after a pause")
	game.round_state.finish()
	await process_frame
	game.role.pressed.emit()
	game.play.pressed.emit()
	await advance(12)
	stage = game.stage
	var dummy = stage.player
	stage.hunter_brain.set_physics_process(false)
	dummy.stamina.current = 0.0
	dummy.stamina.exhausted = true
	touch(stage.hud,3,stage.hud.cola_center(),true)
	await advance(2)
	check(dummy.ability.drinking>2.9 and dummy.ability.boost_left==0 and dummy.ability.cola_remaining>20.9,"Cola begins with 3 s windup and 21 s cooldown")
	await advance(180)
	check(dummy.ability.boost_left>8.9,"Cola grants nine seconds of boost after drinking")
	dummy.stamina.current = 12.0
	stage.hud.fast = true
	stage.hud.stick = Vector2(0,-1)
	await advance(8)
	check(absf(dummy.velocity.z+6.3*1.7)<.06 and is_equal_approx(dummy.stamina.current,12.0),"Cola boosts sprint speed and prevents stamina drain")
	stage.hud.stick = Vector2.ZERO
	await advance(540)
	check(dummy.ability.boost_left==0 and dummy.ability.cola_remaining>8.8,"Cola boost ends while cooldown remains")
	for profile_index in [1,2]:
		game.round_state.finish()
		await process_frame
		game.practice_killer_override = profile_index
		game.play.pressed.emit()
		await advance(12)
		stage = game.stage
		killer = stage.hunter
		killer.position = Vector3(0,0,5.5)
		stage.hunter_brain.refresh_left = 0
		await advance(12)
		check(killer.timers[1]>0,"bot "+killer.profile.resource_name+" casts a real ranged ability")
	quit(failures)
