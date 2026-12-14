extends Node3D

const SurvivalRound := preload("res://systems/SurvivalRound.gd")

var round_state: SurvivalRound
var status := Label.new()
var sun := DirectionalLight3D.new()
var stage
var menu := CanvasLayer.new()
var quality := Button.new()
var play := Button.new()
var active := false
var role := Button.new()
var profiles: Array[Resource] = preload("res://characters/Roster.gd").PROFILES
var network := preload("res://multiplayer/Session.gd").new()
var multiplayer_button := Button.new()
var selection := 0
var practice_killer_override := -1

func _ready():
	var keys := {"left":KEY_A,"right":KEY_D,"forward":KEY_W,"back":KEY_S}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event := InputEventKey.new()
			event.physical_keycode = keys[action]
			InputMap.action_add_event(action,event)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("142232")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9c2da")
	env.ambient_light_energy = .64
	env.fog_enabled = true
	env.fog_light_color = Color("253c49")
	env.fog_density = .031
	world.environment = env
	add_child(world)
	sun.rotation_degrees = Vector3(-48,-34,0)
	sun.light_color = Color("98c2df")
	sun.light_energy = .72
	add_child(sun)
	add_child(menu)
	var box := VBoxContainer.new()
	menu.add_child(box)
	box.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	box.offset_left = 86
	box.offset_top = -221
	box.offset_right = 566
	box.offset_bottom = 225
	box.add_theme_constant_override("separation",16)
	title(box,"HUSHLINE",84,"f4edda")
	title(box,"GLASS HOUSE",24,"b3cfcd")
	box.add_child(status)
	status.custom_minimum_size.y = 24
	status.add_theme_font_size_override("font_size",20)
	status.modulate = Color("ffc08e")
	for button in [play,role,multiplayer_button,quality]:
		box.add_child(button)
		button.custom_minimum_size = Vector2(480,64)
		button.add_theme_font_size_override("font_size",25)
		for state in ["normal","hover","pressed"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("953b28" if button==play else "162934")
			if state!="normal":
				style.bg_color = style.bg_color.lightened(.18)
			style.border_width_left = 5
			style.border_color = Color("ffbc80")
			button.add_theme_stylebox_override(state,style)
	play.pressed.connect(enter_arena)
	multiplayer_button.text = "Multiplayer"
	multiplayer_button.pressed.connect(open_network)
	network.name = "Network"
	add_child(network)
	network.online_closed.connect(func(): menu.show())
	network.arena_visible.connect(func(shown): stage.visible = not shown)
	quality.pressed.connect(toggle_quality)
	role.pressed.connect(switch_role)
	update_role_label()
	Engine.max_fps = 60
	toggle_quality()
	stage = preload("res://lobby/Platform.gd").new()
	stage.profile = profiles[selection]
	add_child(stage)

func title(parent,caption,points,color):
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size",points)
	label.modulate = Color(color)
	parent.add_child(label)

func toggle_quality():
	var lite := Engine.max_fps == 60
	Engine.max_fps = 30 if lite else 60
	sun.shadow_enabled = not lite
	get_viewport().scaling_3d_scale = .75 if lite else 1.0
	quality.text = "Grafis   /   Hemat   •   30 FPS" if lite else "Grafis   /   Tinggi   •   60 FPS"

func switch_role():
	selection = (selection+1)%profiles.size()
	stage.show_character(profiles[selection])
	update_role_label()

func update_role_label():
	var kind := "Survivor" if not profiles[selection].has_meta("controller") else "Killer"
	role.text = "%s  /  %s   ›" % [kind,profiles[selection].resource_name]
	update_play_button()

func update_play_button():
	play.disabled = round_state != null and not round_state.ended
	multiplayer_button.disabled = play.disabled
	if play.disabled:
		show_wait_time(ceili(round_state.time_left))
		return
	play.text = "Mulai Bertahan Hidup" if not profiles[selection].has_meta("controller") else "Latihan Killer"

func open_network():
	if active or (round_state != null and not round_state.ended):
		return
	menu.hide()
	network.open(selection)

func enter_arena():
	if active or network.room_layer.visible or network.in_room or (round_state != null and not round_state.ended):
		return
	active = true
	status.text = ""
	menu.hide()
	round_state = SurvivalRound.new()
	add_child(round_state)
	round_state.clock_changed.connect(show_wait_time)
	round_state.finished.connect(on_round_finished)
	remove_child(stage)
	stage.queue_free()
	var arena := preload("res://systems/MapManager.gd").new()
	arena.profile = profiles[selection]
	arena.hunter_profile_index = practice_killer_override
	stage = arena
	add_child(arena)
	round_state.clock_changed.connect(arena.survival_hud.show_clock)
	arena.survival_hud.show_clock(ceili(round_state.time_left))
	arena.survivor_eliminated.connect(on_survivor_eliminated)
	arena.practice_cleared.connect(round_state.finish)

func on_survivor_eliminated(is_local: bool):
	if not active or round_state == null or round_state.ended:
		return
	round_state.add_elimination_time()
	if is_local:
		status.text = "Kamu Tertangkap"
		show_lobby.call_deferred()

func on_round_finished():
	if active:
		if not profiles[selection].has_meta("controller"):
			status.text = "Kamu Selamat"
		elif stage.remaining_targets == 0:
			status.text = "Semua Target Tertangkap"
		else:
			status.text = "Waktu Latihan Habis"
		show_lobby.call_deferred()
	elif round_state != null:
		status.text = "Ronde Selesai"
		update_play_button()
	round_state.queue_free()
	round_state = null

func show_wait_time(seconds: int):
	if not active and play.disabled:
		play.text = "Ronde Berakhir Dalam %02d:%02d" % [floori(seconds/60.0),seconds%60]

func show_lobby():
	if not active:
		return
	active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	remove_child(stage)
	stage.queue_free()
	stage = preload("res://lobby/Platform.gd").new()
	stage.profile = profiles[selection]
	add_child(stage)
	update_play_button()
	menu.show()
