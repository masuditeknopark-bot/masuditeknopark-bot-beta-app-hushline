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
	for physical in [false,true]:
		var walk := InputEventKey.new()
		if physical:
			walk.physical_keycode = KEY_W
		else:
			walk.keycode = KEY_W
		walk.pressed = true
		Input.parse_input_event(walk)
		Input.flush_buffered_events()
		assert(hud.movement().y == -1)
		walk = walk.duplicate()
		walk.pressed = false
		Input.parse_input_event(walk)
		Input.flush_buffered_events()
		assert(hud.movement() == Vector2.ZERO)
	touch.pressed = true
	hud._input(touch)
	var look := InputEventScreenTouch.new()
	look.index = 2
	look.pressed = true
	look.position = hud.size * 0.5
	hud._input(look)
	var swipe := InputEventScreenDrag.new()
	swipe.index = 2
	swipe.relative = Vector2(10,5)
	aim = Vector2.ZERO
	hud._input(swipe)
	assert(aim == swipe.relative and hud.movement().x > .99)
	look.pressed = false
	hud._input(look)
	touch.canceled = true
	hud._input(touch)
	assert(hud.stick == Vector2.ZERO)
	touch.canceled = false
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
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	click.position = hud.killer_center(1)
	hud._unhandled_input(click)
	assert(hud.take_killer_requests() == [1])
	click.position = hud.movement_button(0)
	hud._unhandled_input(click)
	assert(hud.sprint_pressed())
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
	drag.relative = Vector2(8,4)
	aim = Vector2.ZERO
	hud._unhandled_input(drag)
	assert(aim == drag.relative)
	print("PASS keyboard, touch, camera, mouse and duplicate suppression")
	quit()
