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
	var soldier = stage.player
	var killer = stage.hunter
	check(soldier.profile.resource_name=="Soldier","select Soldier")
	stage.hunter_brain.set_physics_process(false)
	killer.controls.stick = Vector2.ZERO
	soldier.position = Vector3(0,0,12)
	killer.position = Vector3(0,0,10.25)
	await advance(4)
	stage.hud.stick = Vector2(1,0)
	key(stage.hud,KEY_Q)
	await advance(2)
	check(is_equal_approx(soldier.velocity.x,3.65/1.5),"survivor cast slows by 1.5x")
	stage.hud.stick = Vector2.ZERO
	await advance(56)
	check(not killer.condition.is_stunned() and soldier.ability.casting==0,"Stab respects its windup")
	await advance(5)
	check(killer.condition.stun_left>2.9 and soldier.ability.cooldowns()[0]>28.9,"Stab stuns for 2.99 s on a 30 s cooldown")
	killer.controls.stick = Vector2(0,-1)
	killer.controls.killer_requests.append(0)
	var before: Vector3 = killer.position
	await advance(22)
	check(killer.position.distance_to(before)<.08 and killer.timers[0]==0,"stun blocks killer movement and skills")
	killer.controls.stick = Vector2.ZERO
	await advance(162)
	check(killer.condition.slow_left>2.8 and is_equal_approx(killer.condition.speed_factor(),.1),"Stab applies 10x slow after stun")
	key(stage.hud,KEY_V)
	soldier.pivot.rotation.y = 1.0
	await advance(12)
	check(stage.hud.shiftlock and soldier.boom.position.x>.6 and is_equal_approx(soldier.avatar.rotation.y,1.0+PI),"shift lock offsets camera and faces aim without moving")
	var gauge := preload("res://systems/Stamina.gd").new()
	check(gauge.step(9.89,true,false) and gauge.current>0,"stamina lasts until 9.9 seconds")
	check(not gauge.step(.01,true,false) and gauge.exhausted and gauge.current<.001,"stamina empties at 9.9 seconds")
	gauge.step(6.09,false,false)
	check(gauge.current<gauge.maximum,"stamina is not full before 6.0999 seconds")
	gauge.step(.0099,false,false)
	check(is_equal_approx(gauge.current,gauge.maximum) and not gauge.exhausted,"stamina fills in 6.0999 seconds")
	game.round_state.finish()
	await process_frame
	while game.selection != 0:
		game.role.pressed.emit()
	game.play.pressed.emit()
	await advance(12)
	stage = game.stage
	var noob = stage.player
	stage.hunter_brain.set_physics_process(false)
	stage.hunter.set_physics_process(false)
	killer = stage.hunter
	killer.position = noob.position+Vector3(0,0,-15)
	var ally = stage.allies[0]
	ally.ai_enabled = false
	ally.position = noob.position+Vector3(-4,0,0)
	touch(stage.hud,4,stage.hud.fourth_center(),true)
	stage.hud.stick = Vector2(0,-1)
	await advance(5)
	check(noob.ability.hearing and ally.highlighted and not killer.highlighted and absf(noob.velocity.z+.72)<.01,"Hear button highlights the nearest teammate with one fifth movement")
	key(stage.hud,KEY_R)
	await advance(3)
	check(not noob.ability.hearing and not ally.highlighted,"Hear can be canceled immediately")
	stage.hud.stick = Vector2.ZERO
	touch(stage.hud,3,stage.hud.cola_center(),true)
	await advance(2)
	check(noob.ability.windup_left>3.05 and noob.ability.boost_left==0 and noob.ability.cooldowns()[2]>25.5,"Cola begins with 3.10 s windup and 25.55 s cooldown")
	await advance(187)
	check(noob.ability.boost_left>10.9,"Cola grants eleven seconds of boost after drinking")
	noob.stamina.current = 12.0
	noob.stamina.exhausted = true
	stage.hud.fast = true
	stage.hud.stick = Vector2(0,-1)
	await advance(8)
	check(absf(noob.velocity.z+3.6*2.0)<.06 and is_equal_approx(noob.stamina.current,12.0),"Cola allows sprint at 2x walking speed without stamina drain")
	stage.hud.stick = Vector2.ZERO
	await advance(660)
	check(noob.ability.boost_left==0 and noob.ability.cooldowns()[2]>11,"Cola boost ends while cooldown remains")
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
