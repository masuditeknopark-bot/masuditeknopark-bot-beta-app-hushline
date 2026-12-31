extends Node3D

const SurvivalRound := preload("res://systems/SurvivalRound.gd")
const Prefs := preload("res://systems/GameSettings.gd")
const Wallet := preload("res://systems/PlayerPoints.gd")

var round_state: SurvivalRound
var status := Label.new()
var sun := DirectionalLight3D.new()
var stage
var menu := CanvasLayer.new()
const Arenas := preload("res://maps/Arenas.gd")
var skin_picker := OptionButton.new()
var wave_button := Button.new()
var map_picker := OptionButton.new()
var ability_info := Button.new()
var guide := preload("res://UI/AbilityGuide.gd").new()
var quality := Button.new()
var settings_button := Button.new()
var shop_button := Button.new()
var shop := preload("res://UI/ShopMenu.gd").new()
var settings := preload("res://UI/SettingsMenu.gd").new()
var fps_readout := Label.new()
var fps_refresh := 0.0
var quality_level := -1
var render_far := 60.0
var environment := Environment.new()
var sky_material: ShaderMaterial
var sky_state := -1
var frame_ms := 0.0
var play := Button.new()
var active := false
var role := Button.new()
var previous := Button.new()
var next := Button.new()
var skill_line := Label.new()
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
			# Some Android keyboards only report the logical key.
			var logical := InputEventKey.new()
			logical.keycode = keys[action]
			InputMap.action_add_event(action,logical)
	var world := WorldEnvironment.new()
	var env := environment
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
	build_menu()
	Wallet.load_wallet()
	add_child(shop)
	shop_button.pressed.connect(shop.open)
	shop.purchased.connect(update_play_button)
	shop.purchased.connect(refresh_skin_picker)
	shop.equipped.connect(func(character: int, skin: int):
		if selection != character:
			switch_role(character-selection)
		skin_picker.select(skin)
		stage.model.apply_skin(skin))
	add_child(settings)
	settings_button.pressed.connect(func(): settings.popup_centered())
	settings.changed.connect(apply_settings)
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 12
	add_child(hud_layer)
	hud_layer.add_child(fps_readout)
	fps_readout.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fps_readout.offset_left = -310
	fps_readout.add_theme_font_size_override("font_size",15)
	fps_readout.offset_right = -20
	fps_readout.offset_top = 16
	fps_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_readout.add_theme_constant_override("outline_size",6)
	Prefs.apply_audio()
	add_child(guide)
	ability_info.pressed.connect(func(): guide.open_for(selection,profiles[selection]))
	var practice := preload("res://UI/PracticeMenu.gd").new()
	add_child(practice)
	practice.chosen.connect(enter_arena)
	practice.minigame.connect(func(mode): enter_arena(false,mode))
	play.pressed.connect(practice.show)
	multiplayer_button.text = "Multiplayer"
	multiplayer_button.pressed.connect(open_network)
	network.name = "Network"
	add_child(network)
	network.online_closed.connect(func(): menu.show())
	network.arena_visible.connect(func(shown):
		stage.visible = not shown
		stage.process_mode = Node.PROCESS_MODE_DISABLED if shown else Node.PROCESS_MODE_INHERIT
	)
	quality.pressed.connect(toggle_quality)
	role.pressed.connect(switch_role)
	update_role_label()
	Engine.max_fps = 60
	toggle_quality()
	stage = preload("res://lobby/Platform.gd").new()
	stage.profile = profiles[selection]
	add_child(stage)
	stage.set_low_power_mode(quality_level == 0 or bool(Prefs.value("potato")) or int(Prefs.value("processing")) == 2)
	stage.model.apply_skin(skin_picker.selected)

func build_menu():
	var fade := ColorRect.new()
	menu.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Shader.new()
	gradient.code = """
shader_type canvas_item;
void fragment() {
	float dark = 0.98 - smoothstep(0.24, 0.67, UV.x);
	dark = max(dark, smoothstep(0.69, 0.99, UV.y));
	dark = max(dark, 0.75*smoothstep(0.88, 1.08, UV.x));
	COLOR = vec4(0.03, 0.026, 0.051, clamp(dark, 0.0, 1.0));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = gradient
	fade.material = mat
	var box := VBoxContainer.new()
	menu.add_child(box)
	box.anchor_left = .078
	box.anchor_right = .078
	box.anchor_top = .5
	box.anchor_bottom = .5
	box.offset_top = -335
	box.offset_right = 448
	box.offset_bottom = 243
	box.add_theme_constant_override("separation",6)
	var wordmark := preload("res://lobby/Wordmark.gd").new()
	box.add_child(wordmark)
	map_picker.item_selected.connect(func(index):
		wordmark.map_title = Arenas.NAMES[index].to_upper()
		wordmark.queue_redraw()
	)
	box.add_child(status)
	status.custom_minimum_size.y = 26
	status.add_theme_font_size_override("font_size",19)
	status.modulate = Color("ffa68b")
	for button in [play,multiplayer_button,quality,settings_button,shop_button,ability_info]:
		box.add_child(button)
		stylize(button)
		button.custom_minimum_size = Vector2(448,62 if button==play else 44)
		button.add_theme_font_size_override("font_size",23 if button==quality else 25)
	ability_info.text = "Info Ability"
	for title in Arenas.NAMES:
		map_picker.add_item(title)
	box.add_child(map_picker)
	var cosmetics := HBoxContainer.new()
	box.add_child(cosmetics)
	for title in ["Skin Asli","Skin Es","Skin Senja"]:
		skin_picker.add_item(title)
	cosmetics.add_child(skin_picker)
	skin_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skin_picker.item_selected.connect(func(index): stage.model.apply_skin(index))
	wave_button.text = "Emote Lambaian"
	cosmetics.add_child(wave_button)
	wave_button.pressed.connect(func(): stage.model.preview_wave())
	var credits := AcceptDialog.new()
	var credit_text := RichTextLabel.new()
	credit_text.custom_minimum_size = Vector2(660,340)
	credit_text.bbcode_enabled = true
	credits.add_child(credit_text)
	add_child(credits)
	var credits_button := Button.new()
	cosmetics.add_child(credits_button)
	var refresh_credits := func():
		credits_button.text = Prefs.phrase("Credits","Kredit","クレジット")
		credits.title = credits_button.text
		credits.get_ok_button().text = Prefs.phrase("Close","Tutup","閉じる")
		var notice := Prefs.phrase(
			"This is a fanmade game. I don't steal someone else's copyright. All assets are credited.",
			"Ini game buatan penggemar. Saya menghormati hak cipta orang lain. Semua aset mencantumkan kredit.",
			"これはファン制作のゲームです。他者の著作権を尊重し、すべての素材のクレジットを記載しています。")
		credit_text.text = "[center][font_size=30]%s[/font_size]\n\n[font_size=25]Forsaken  •  Die of Death[/font_size][/center]\n\n" % notice
		credit_text.text += "Generator Forsaken — anthonymiguel5858 (Sketchfab Standard)\nhttps://sketchfab.com/3d-models/generator-forsaken-709a31e9389a4fadbe1bebc07fbafcfe\n\n"
		credit_text.text += "Milestone 4 Noli — amogusstrikesback2 (CC BY 4.0) · Adapted rig and animation\nhttps://sketchfab.com/3d-models/milestone-4-noli-18c66822611e4ec7b24460d0a7d47b1c\n\n"
		credit_text.text += "milestone 4 azure — amogusstrikesback2 (CC BY 4.0)\nhttps://skfb.ly/pLUAQ\n"
		credit_text.text += Prefs.phrase("Adapted scale and tentacle animations.","Adaptasi skala dan animasi tentakel.","スケールと触手アニメーションを調整。")
		credit_text.text += "\n\n1x4 milestone 4 — amogusstrikesback2 (CC BY 4.0)\nhttps://sketchfab.com/3d-models/1x4-milestone-4-83e416aaa88c4409a80856a193aafd67\n"
		credit_text.text += Prefs.phrase("Adapted sword placement and animation.","Adaptasi posisi pedang dan animasi.","剣の位置とアニメーションを調整。")
		credit_text.text += "\n\nRochas313 (parasite) & nosoi tree — amogusstrikesback2 (CC BY 4.0)\n"
		credit_text.text += Prefs.phrase("See the README for model links and adaptation details.","Tautan model dan detail adaptasi ada di README.","モデルのリンクと変更の詳細はREADMEを参照してください。")
		credit_text.text += "\n\nFlowers - [lb]ROBLOX[rb] — Joseph (CC BY 4.0)\nhttps://sketchfab.com/3d-models/flowers-roblox-ff63f4d6c1cd43339af6edbb0f441ccf\n"
		credit_text.text += Prefs.phrase("Adapted rig, material and animation.","Adaptasi rig, material, dan animasi.","リグ、マテリアル、アニメーションを調整。")
		credit_text.text += "\n\nhttps://creativecommons.org/licenses/by/4.0/"
	settings.changed.connect(refresh_credits)
	refresh_credits.call()
	credits_button.pressed.connect(func(): credits.popup_centered(Vector2i(720,430)))
	map_picker.custom_minimum_size.y = 44
	var versions := preload("res://UI/GameVersion.gd").new()
	add_child(versions)
	var version_button := Button.new()
	version_button.text = "Game Version"
	version_button.custom_minimum_size.y = 44
	version_button.add_theme_font_size_override("font_size",22)
	stylize(version_button)
	box.add_child(version_button)
	version_button.pressed.connect(versions.open)
	var carousel := VBoxContainer.new()
	menu.add_child(carousel)
	carousel.anchor_left = preload("res://lobby/Platform.gd").STAGE_X
	carousel.anchor_right = carousel.anchor_left
	carousel.anchor_top = 1
	carousel.anchor_bottom = 1
	carousel.offset_left = -280
	carousel.offset_right = 280
	carousel.offset_top = -142
	carousel.offset_bottom = -20
	carousel.add_theme_constant_override("separation",6)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	carousel.add_child(row)
	for button in [previous,role,next]:
		row.add_child(button)
		stylize(button)
		button.custom_minimum_size = Vector2(346 if button==role else 77,68)
		button.add_theme_font_size_override("font_size",25 if button==role else 36)
	previous.text = "‹"
	next.text = "›"
	previous.pressed.connect(switch_role.bind(-1))
	next.pressed.connect(switch_role)
	skill_line.clip_text = true
	skill_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill_line.add_theme_font_size_override("font_size",18)
	skill_line.modulate = Color("d9bbbe")
	carousel.add_child(skill_line)

func stylize(button: Button):
	for state in ["normal","hover","pressed","disabled","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("c3233f" if button==play else "191723ed")
		if state=="hover" or state=="pressed":
			style.bg_color = style.bg_color.lightened(.16)
		elif state=="disabled":
			style.bg_color = Color("1a1622")
		style.border_color = Color("513343")
		style.set_border_width_all(1)
		if button==play and state!="disabled":
			style.border_color = Color("ff5969")
		if state=="focus":
			style.draw_center = false
			style.border_color = Color("f88e98")
		style.set_corner_radius_all(4)
		button.add_theme_stylebox_override(state,style)
	button.add_theme_color_override("font_color",Color("fff6ed"))
	button.add_theme_color_override("font_disabled_color",Color("f4b7bd"))

func toggle_quality():
	quality_level = posmod(quality_level+1,3)
	apply_settings()

func apply_settings():
	TranslationServer.set_locale(["en","id","ja"][clampi(int(Prefs.value("language")),0,2)])
	var lite := quality_level == 0
	var ultra := quality_level == 2
	var potato := bool(Prefs.value("potato"))
	var limit := int(Prefs.value("fps_limit"))
	Engine.max_fps = 30 if potato else ((30 if lite else 60) if limit==0 else maxi(limit,0))
	var high_render := int(Prefs.value("high_render"))
	var enhanced := not potato and (high_render == 1 or (high_render == -1 and ultra))
	var shadows := int(Prefs.value("higher_shadows"))
	var high_shadows := ultra if shadows < 0 else shadows == 1
	var processing := int(Prefs.value("processing"))
	var cpu_lite := potato or processing == 2
	if is_instance_valid(stage) and stage.has_method("set_low_power_mode"):
		stage.set_low_power_mode(potato or lite or cpu_lite)
	sun.shadow_enabled = not potato and ((not lite or enhanced) if shadows<0 else shadows==1)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high_shadows and not cpu_lite else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 38.0 if cpu_lite else (85.0 if high_shadows else 50.0)
	var viewport := get_viewport()
	var base_scale := (1.0 if not lite or processing==1 else .75) if high_render<0 else (1.0 if high_render==1 else .75)
	var resolution := int(Prefs.value("resolution_percent"))
	viewport.scaling_3d_scale = .1 if potato else (clampf(resolution*.01,.1,1.0) if resolution>0 else base_scale)
	viewport.use_occlusion_culling = not potato and OS.get_processor_count() >= 4
	RenderingServer.directional_shadow_atlas_set_size(2048 if sun.shadow_enabled and (enhanced or high_shadows) else 1024,true)
	viewport.mesh_lod_threshold = 5.0 if potato else (3.0 if cpu_lite else 1.0)
	viewport.positional_shadow_atlas_size = 2048 if high_shadows and not cpu_lite else 0
	viewport.set_meta("ultra_graphics",ultra and high_shadows and not cpu_lite)
	environment.glow_enabled = enhanced or (ultra and not potato)
	environment.fog_enabled = not potato
	environment.glow_intensity = 1.25
	environment.glow_bloom = .26
	environment.glow_strength = 1.12
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	configure_sky(enhanced)
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if enhanced and not ultra else Environment.REFLECTION_SOURCE_BG
	var names := [Prefs.phrase("Low","Hemat","低"),Prefs.phrase("High","Tinggi","高"),"Ultra"]
	var rate := "%d FPS" % Engine.max_fps if Engine.max_fps>0 else "∞ FPS"
	quality.text = "%s   /   %s   •   %s" % [Prefs.phrase("Graphics","Grafis","グラフィック"),Prefs.phrase("Potato","Kentang","軽量") if potato else names[quality_level],rate]
	var distance := int(Prefs.value("render_distance"))
	render_far = 60.0 if potato else (10000.0 if distance<0 else (float([60,100,140][quality_level]) if distance==0 else float(distance)))
	apply_camera_distance()
	settings_button.text = Prefs.phrase("Settings","Pengaturan","設定")
	shop_button.text = Prefs.phrase("Shop","Toko","ショップ")
	multiplayer_button.text = Prefs.phrase("Multiplayer","Multiplayer","マルチプレイ")
	ability_info.text = Prefs.phrase("Ability Info","Info Ability","アビリティ情報")
	wave_button.text = Prefs.phrase("Wave Emote","Emote Lambaian","手を振る")
	skin_picker.set_item_text(0,Prefs.phrase("Default Skin","Skin Asli","標準スキン"))
	skin_picker.set_item_text(1,Prefs.phrase("Ice Skin","Skin Es","氷のスキン"))
	skin_picker.set_item_text(2,Prefs.phrase("Dusk Skin","Skin Senja","夕暮れのスキン"))
	fps_readout.visible = not potato and bool(Prefs.value("fps_show"))
	update_play_button()

const DEFAULT_LMS_SKY := "res://assets/lms_storm.jpg"
const LMS_SKIES := {
	"res://audio/lms_plead.mp3": "res://assets/lms_plead.jpg",
}
var lms_panorama := ""
var enhanced_sky := false
var storm_sky: Sky

func configure_sky(enabled: bool):
	enhanced_sky = enabled
	if not lms_panorama.is_empty():
		if not storm_sky:
			storm_sky = Sky.new()
			storm_sky.radiance_size = Sky.RADIANCE_SIZE_32
			if lms_panorama == LMS_SKIES["res://audio/lms_plead.mp3"]:
				var ceiling := ShaderMaterial.new()
				ceiling.shader = preload("res://assets/plead_ceiling.gdshader")
				ceiling.set_shader_parameter("panels", load(lms_panorama))
				storm_sky.sky_material = ceiling
			else:
				var panorama := PanoramaSkyMaterial.new()
				panorama.panorama = load(lms_panorama)
				storm_sky.sky_material = panorama
		environment.sky = storm_sky
		environment.background_mode = Environment.BG_SKY
		environment.fog_sky_affect = .09
		return
	environment.background_mode = Environment.BG_SKY if enabled else Environment.BG_COLOR
	environment.fog_sky_affect = .48 if enabled else 1.0
	if not enabled:
		environment.sky = null
		sky_material = null
		return
	if environment.sky:
		return
	sky_state = -1
	sky_material = ShaderMaterial.new()
	sky_material.shader = preload("res://assets/high_sky.gdshader")
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_512
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.sky_material = sky_material
	environment.sky = sky

func apply_camera_distance():
	var camera := get_viewport().get_camera_3d()
	if camera and not is_equal_approx(camera.far,render_far):
		camera.far = render_far

func refresh_skin_picker():
	var extra: Array = Wallet.EXTRA_SKINS.get(selection,[])
	if skin_picker.item_count == 3+extra.size() and (extra.is_empty() or skin_picker.get_item_text(3) == extra[0]):
		if selection in [1,5]: skin_picker.set_item_disabled(3,not Wallet.owns(Wallet.WHIMISCAL if selection == 1 else Wallet.AZURE_CLASSIC))
		return
	if skin_picker.selected >= 3:
		skin_picker.select(0)
	while skin_picker.item_count > 3:
		skin_picker.remove_item(skin_picker.item_count-1)
	for title in extra:
		skin_picker.add_item(title)
	if selection in [1,5]: skin_picker.set_item_disabled(3,not Wallet.owns(Wallet.WHIMISCAL if selection == 1 else Wallet.AZURE_CLASSIC))

func switch_role(direction := 1):
	selection = posmod(selection+direction,profiles.size())
	stage.show_character(profiles[selection])
	refresh_skin_picker()
	stage.model.apply_skin(skin_picker.selected)
	update_role_label()

func update_role_label():
	var kind := "Survivor" if not profiles[selection].has_meta("controller") else "Killer"
	role.text = "%s  /  %s" % [kind,profiles[selection].resource_name]
	var key := "skill_labels" if kind=="Killer" else "survivor_labels"
	var skills: PackedStringArray = profiles[selection].get_meta(key,PackedStringArray())
	var separator := "   ·   "
	skill_line.text = separator.join(skills)
	if skills.size() > 4:
		skill_line.text = separator.join(skills.slice(0,3))+"\n"+separator.join(skills.slice(3))
	update_play_button()

func update_play_button():
	var locked := not Wallet.owns(selection)
	var busy := round_state != null and not round_state.ended
	play.disabled = busy or locked
	multiplayer_button.disabled = busy
	play.text = "Practice"
	if locked:
		play.text = "%s   /   %d PP" % [Prefs.phrase("Locked","Terkunci","未購入"),Wallet.PRICES[selection]]

func open_network():
	if active or (round_state != null and not round_state.ended):
		return
	menu.hide()
	network.arena_index = map_picker.selected
	network.local_skin = skin_picker.selected
	network.open(selection)

func enter_arena(custom := false, mode := 0):
	if active or not Wallet.owns(selection) or network.room_layer.visible or network.in_room or (round_state != null and not round_state.ended):
		return
	active = true
	status.text = ""
	menu.hide()
	var panel
	var prepared: Node3D
	var map_title: String = Arenas.NAMES[map_picker.selected]
	if DisplayServer.get_name() != "headless":
		panel = preload("res://UI/LoadingPanel.gd").new()
		panel.layer = 100
		add_child(panel)
		await panel.stage("Map  /  "+map_title,5)
		prepared = Arenas.MAPS[map_picker.selected].new()
		add_child(prepared)
		await panel.stage("Textures & shadows",40)
		await panel.stage("Characters & navigation",65)
		remove_child(prepared)
	round_state = SurvivalRound.new()
	add_child(round_state)
	round_state.finished.connect(on_round_finished)
	remove_child(stage)
	stage.queue_free()
	var arena := preload("res://systems/MapManager.gd").new()
	arena.custom = custom
	arena.mode = mode
	if mode in [1,2,3]: round_state.time_left = [0,180,60,150][mode]
	arena.profile = profiles[selection]
	arena.round_state = round_state
	arena.arena_index = map_picker.selected
	arena.local_skin = skin_picker.selected
	if mode in [2,3] and profiles[selection].has_meta("controller"):
		arena.profile = profiles[0]
		arena.local_skin = 0
	arena.hunter_profile_index = practice_killer_override
	arena.prepared_map = prepared
	if panel:
		arena.process_mode = Node.PROCESS_MODE_DISABLED
		round_state.process_mode = Node.PROCESS_MODE_DISABLED
	stage = arena
	add_child(arena)
	if custom:
		round_state.process_mode = Node.PROCESS_MODE_DISABLED
		if panel:
			await panel.stage("Custom Practice",90)
			panel.queue_free()
		arena.process_mode = Node.PROCESS_MODE_INHERIT
		arena.survival_hud.timer.text = "CUSTOM"
		arena.survival_hud.banner.hide()
		arena.survivor_eliminated.connect(func(local):
			if local: round_state.finish())
		var commands := preload("res://UI/PracticeCommands.gd").new()
		arena.add_child(commands)
		return
	if not mode:
		Wallet.set_active(true)
		arena.player.points_earned.connect(Wallet.add)
	round_state.clock_changed.connect(arena.survival_hud.show_clock)
	if not mode: round_state.update_survivors(arena.remaining_targets)
	arena.survival_hud.show_clock(ceili(round_state.time_left))
	arena.survivor_eliminated.connect(on_survivor_eliminated)
	arena.practice_cleared.connect(round_state.finish)
	if panel:
		await panel.stage("Rendering  /  "+map_title,90)
		arena.process_mode = Node.PROCESS_MODE_INHERIT
		round_state.process_mode = Node.PROCESS_MODE_INHERIT
		panel.queue_free()

func on_survivor_eliminated(is_local: bool):
	if not active or round_state == null or round_state.ended:
		return
	if stage.mode == 4:
		if stage.remaining_targets == 0:
			round_state.finish()
		return
	if is_local or (stage.mode == 3 and stage.remaining_targets <= 1):
		round_state.finish()
	elif stage.mode:
		return
	else:
		round_state.update_survivors(stage.remaining_targets,true)

func on_round_finished():
	if active and stage.mode:
		var won: bool = stage.remaining_targets == 0 if stage.profile.has_meta("controller") else stage.player.health.current > 0
		status.text = "You win!" if won else "You lost!"
		if stage.mode == 4:
			var as_killer: bool = stage.player == stage.killers[0]
			var killer_down: bool = stage.killers[0].health.current == 0
			if not killer_down and stage.remaining_targets > 0:
				status.text = "Draw"
			elif as_killer != killer_down:
				var reward := 155 if as_killer else 125
				Wallet.add(reward)
				status.text = "You win!  +%d PP" % reward
			else:
				status.text = "You lost!"
		stage.survival_hud.banner.text = status.text
		stage.process_mode = Node.PROCESS_MODE_DISABLED
		round_state.queue_free()
		round_state = null
		get_tree().create_timer(2.0).timeout.connect(show_lobby)
		return
	if active and stage.custom:
		round_state.queue_free()
		round_state = null
		stage.process_mode = Node.PROCESS_MODE_DISABLED
		show_lobby.call_deferred()
		return
	if active:
		Wallet.set_active(false)
		var playing_killer: bool = profiles[selection].has_meta("controller")
		if playing_killer and stage.remaining_targets == 0:
			Wallet.add(155)
		elif not playing_killer and stage.player.health.current > 0:
			Wallet.add(125)
		if not profiles[selection].has_meta("controller"):
			status.text = round_state.winner(stage.player.health.current == 0)
		elif stage.remaining_targets == 0:
			status.text = round_state.winner(true)
		else:
			status.text = round_state.winner(false)
		if stage.player.health.current == 0:
			get_tree().create_timer(3.0).timeout.connect(show_lobby)
		else:
			show_lobby.call_deferred()
	round_state.queue_free()
	round_state = null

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
	stage.set_low_power_mode(quality_level == 0 or bool(Prefs.value("potato")) or int(Prefs.value("processing")) == 2)
	stage.model.apply_skin(skin_picker.selected)
	update_play_button()
	menu.show()

func _process(delta: float):
	apply_camera_distance()
	if fps_readout.visible:
		frame_ms = lerpf(frame_ms,delta*1000.0,.15)
		fps_refresh -= delta
		if fps_refresh <= 0.0:
			var vp := get_viewport()
			var calls := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			var objects := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
			fps_readout.text = "%d FPS   %.1f ms   RAM %.0f MiB\n%d draws   %d objects" % [
				Engine.get_frames_per_second(),frame_ms,OS.get_static_memory_usage()/1048576.0,calls,objects]
			fps_refresh = .25
	var arena = network.stage if is_instance_valid(network.stage) else stage
	var is_night: bool = is_instance_valid(arena) and "night" in arena and arena.night
	var red: bool = is_instance_valid(arena) and arena.has_method("has_red_sky") and arena.has_red_sky()
	var track: String = arena.terror.current_track if is_instance_valid(arena) and "terror" in arena else ""
	var panorama: String = LMS_SKIES.get(track, DEFAULT_LMS_SKY) if track.begins_with("res://audio/lms_") else ""
	if panorama != lms_panorama:
		lms_panorama = panorama
		environment.sky_rotation = Vector3.ZERO
		environment.sky = null
		storm_sky = null
		configure_sky(enhanced_sky)
	if not panorama.is_empty() and panorama != LMS_SKIES["res://audio/lms_plead.mp3"]:
		environment.sky_rotation.y = fposmod(environment.sky_rotation.y + deg_to_rad(8.0) * delta, TAU)
	red = red or not panorama.is_empty()
	var state := 2 if red else (1 if is_night else 0)
	if sky_material and sky_state != state:
		sky_state = state
		sky_material.set_shader_parameter("horizon", [Color("58829a"),Color("1a293e"),Color("902030")][state])
		sky_material.set_shader_parameter("zenith", [Color("08122b"),Color("020419"),Color("52081b")][state])
	environment.background_color = environment.background_color.lerp(Color("74202f") if red else Color("142232"),minf(delta*5.0,1.0))
	environment.fog_light_color = environment.fog_light_color.lerp(Color("662334") if red else Color("253c49"),minf(delta*5.0,1.0))
	sun.light_energy = move_toward(sun.light_energy,.16 if is_night else .72,delta*.2)
	environment.ambient_light_energy = move_toward(environment.ambient_light_energy,.30 if is_night else .64,delta*.12)
