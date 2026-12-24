extends SceneTree

var aim := Vector2.ZERO

func _initialize():
	run.call_deferred()

func run():
	var game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.enter_arena(true)
	await process_frame
	var hud = game.stage.hud
	hud.configure_survivor(["A","B","C","D"])
	hud.cooldown = 0
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_1
	hud._input(key)
	assert(hud.cast)
	hud.reset_input()
	key.keycode = KEY_Q
	hud._input(key)
	assert(hud.cast)
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = hud.center()+Vector2.RIGHT*76
	hud._input(touch)
	assert(hud.movement().x > .99)
	touch.pressed = false
	hud._input(touch)
	Input.action_press("forward")
	assert(hud.movement().y == -1)
	Input.action_release("forward")
	hud.turned.connect(func(change): aim += change)
	Input.action_press("ui_left")
	hud._process(.1)
	Input.action_release("ui_left")
	assert(aim.x < 0)
	hud.configure_killer(["M1","B"])
	key.keycode = KEY_2
	hud._input(key)
	touch.pressed = true
	touch.position = hud.killer_center(0)
	hud._input(touch)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.device = InputEvent.DEVICE_ID_EMULATION
	hud._unhandled_input(click)
	assert(hud.take_killer_requests() == [1,0])
	click.device = 0
	hud._unhandled_input(click)
	assert(hud.take_killer_requests() == [0])
	print("PASS keyboard, touch, camera, mouse and duplicate suppression")
	quit()
