extends SceneTree

var failures := 0

func _initialize():
	run.call_deferred()

func check(value, caption):
	if value:
		print("PASS ",caption)
	else:
		failures += 1
		push_error(caption)

func touch(hud, id, point, down):
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = point
	e.pressed = down
	hud._input(e)

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.practice_killer_override = 1
	await process_frame
	check(game.menu.visible and game.stage.model.limbs.size()==4,"showcase")
	game.quality.pressed.emit()
	check(game.sun.shadow_enabled and Engine.max_fps==60,"graphics")
	game.quality.pressed.emit()
	check(game.quality.text.contains("Ultra") and Engine.max_fps==60 and game.environment.glow_enabled
		and game.get_viewport().positional_shadow_atlas_size>0,"Ultra enables bloom and local shadows at 60 FPS")
	game.quality.pressed.emit()
	check(not game.environment.glow_enabled and Engine.max_fps==30,"graphics cycles back to Hemat")
	game.quality.pressed.emit()
	game.play.pressed.emit()
	await process_frame
	var p = game.stage.player
	var hud = game.stage.hud
	game.stage.hunter_brain.set_physics_process(false)
	game.stage.hunter.set_physics_process(false)
	for i in 12:
		await physics_frame
	check(p.is_on_floor() and p.camera.current,"spawn and camera")
	touch(hud,1,hud.center()+Vector2(0,-76),true)
	touch(hud,2,Vector2(800,300),true)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.relative = Vector2(45,20)
	hud._input(drag)
	check(p.pivot.rotation.y < -.2 and hud.stick.y == -1,"simultaneous look and joystick")
	p.look(-drag.relative)
	for i in 30:
		await physics_frame
	check(abs(p.position.z-10.2)<.1,"walk")
	touch(hud,3,hud.size-Vector2(118,123),true)
	for i in 150:
		await physics_frame
	check(p.position.z < -5 and p.velocity.z < -6,"run across the arena")
	p.position.z = -59
	p.stamina.current = 100
	for i in 165:
		await physics_frame
	check(p.position.z > -66 and p.position.z < -65,"wall blocks movement")
	touch(hud,1,hud.center(),false)
	touch(hud,4,hud.size-Vector2(281,123),true)
	for i in 16:
		await physics_frame
	check(p.capsule.height < 1.3 and p.velocity.z==0,"crouch and stop")
	Input.action_press("back")
	for i in 60:
		await physics_frame
	Input.action_release("back")
	check(p.position.z > -64,"keyboard")
	p.pivot.rotation.y = PI
	for i in 4:
		await physics_frame
	check(p.boom.get_hit_length() < 3,"camera obstruction")
	touch(hud,5,Vector2(65,60),true)
	await process_frame
	check(not hud.has_signal("exit_requested") and game.active and not game.menu.visible,"old Lobby touch area cannot exit")
	game.round_state.time_left = .01
	await physics_frame
	await process_frame
	check(game.menu.visible and not game.active,"automatic lobby after round expires")
	game.play.pressed.emit()
	await process_frame
	check(game.stage.player.position.z==12,"reset")
	quit(failures)
