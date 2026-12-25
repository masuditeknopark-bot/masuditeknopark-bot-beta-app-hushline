extends CanvasLayer

var close_button := Button.new()
var camera := Camera3D.new()

signal purchased

const Wallet := preload("res://systems/PlayerPoints.gd")
const Roster := preload("res://characters/Roster.gd")
const Prefs := preload("res://systems/GameSettings.gd")
const INK := Color("e8edf5")
const AMBER := Color("ffb264")
const MINT := Color("90e6c6")

var balance_label := Label.new()
var characters := VBoxContainer.new()
var details := VBoxContainer.new()
var preview := SubViewport.new()
var model: Node3D
var character_title := Label.new()
var skin_message := Label.new()
var buy_button := Button.new()
var mode_buttons: Array[Button] = []
var team_buttons: Array[Button] = []
var skins_open := false
var killers_open := false
var selected := 0

func _ready():
	layer = 50
	hide()
	var backdrop := ColorRect.new()
	backdrop.color = Color("060710de")
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	backdrop.add_child(frame)
	frame.anchor_left = .12
	frame.anchor_right = .88
	frame.anchor_top = .065
	frame.anchor_bottom = .935
	frame.add_theme_stylebox_override("panel",surface(Color("111620"),Color("45566c")))
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation",12)
	frame.add_child(panel)
	var header := HBoxContainer.new()
	panel.add_child(header)
	mode_buttons = [
		tab(header,"Role",INK,func(): select_mode(false)),
		tab(header,"Skins",INK,func(): select_mode(true))
	]
	header.add_spacer(false)
	balance_label.add_theme_color_override("font_color",AMBER)
	balance_label.add_theme_font_size_override("font_size",22)
	header.add_child(balance_label)
	header.add_theme_constant_override("separation",16)
	close_button.custom_minimum_size = Vector2(108,48)
	close_button.pressed.connect(hide)
	header.add_child(close_button)
	var teams := HBoxContainer.new()
	panel.add_child(teams)
	team_buttons = [
		tab(teams,"Survivors",Color("ead998"),func(): select_team(false)),
		tab(teams,"Killers",Color("ead998"),func(): select_team(true))
	]
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation",12)
	panel.add_child(columns)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 220
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(scroll)
	characters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(characters)
	var catalog := PanelContainer.new()
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog.add_theme_stylebox_override("panel",surface(Color("111e21"),Color("395d54")))
	columns.add_child(catalog)
	catalog.add_child(details)
	character_title.add_theme_color_override("font_color",MINT)
	character_title.add_theme_font_size_override("font_size",24)
	details.add_child(character_title)
	setup_preview()
	skin_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skin_message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skin_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	details.add_child(skin_message)
	buy_button.custom_minimum_size.y = 56
	buy_button.pressed.connect(buy_selected)
	details.add_child(buy_button)
	visibility_changed.connect(update_preview_rendering)
	select_team(false)

func surface(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	return style

func tab(parent: Control, label: String, accent: Color, selected_action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(145,48)
	button.toggle_mode = true
	button.add_theme_color_override("font_pressed_color",accent)
	button.add_theme_stylebox_override("normal",surface(Color("1a202c"),Color("30384b")))
	button.add_theme_stylebox_override("pressed",surface(Color("243447"),accent))
	button.pressed.connect(selected_action)
	parent.add_child(button)
	return button

func setup_preview():
	var container := SubViewportContainer.new()
	container.custom_minimum_size.y = 120
	container.clip_contents = true
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_child(container)
	preview.own_world_3d = true
	container.add_child(preview)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("16272c")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("d3e9f3")
	environment.environment.ambient_light_energy = .55
	preview.add_child(environment)
	preview.add_child(camera)
	camera.position = Vector3(0,1.8,6)
	camera.look_at(Vector3(0,1.1,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.45
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-.48,-.35,0)
	light.light_energy = .65
	preview.add_child(light)

func open():
	refresh()
	show()
	close_button.grab_focus()

func select_mode(show_skins: bool):
	skins_open = show_skins
	show_character()

func select_team(show_killers: bool):
	killers_open = show_killers
	selected = Roster.KILLERS[0] if show_killers else Roster.SURVIVORS[0]
	rebuild_list()
	show_character()

func rebuild_list():
	for child in characters.get_children():
		characters.remove_child(child)
		child.queue_free()
	for id in (Roster.KILLERS if killers_open else Roster.SURVIVORS):
		var button := tab(characters,Roster.PROFILES[id].resource_name,Color("96cbff"),select_character.bind(id))
		button.custom_minimum_size.y = 58
		button.set_meta("character_id",id)

func select_character(id: int):
	selected = id
	show_character()

func show_character():
	if is_instance_valid(model):
		model.hide()
		model.queue_free()
	var profile := Roster.PROFILES[selected]
	model = load(profile.get_meta("model")).new()
	preview.add_child(model)
	model.dress(profile)
	if skins_open and selected == 5:
		model.apply_skin(3)
	model.rotation.y = -.32
	var height := float(profile.get_meta("visual_height",2.05))
	camera.position.y = height*.5+.45
	camera.look_at(Vector3.UP*height*.5)
	camera.size = height*1.26
	if skins_open and selected == 5:
		model.rotation.y = -.1
		camera.size = height*1.46
	refresh()

func update_preview_rendering():
	preview.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if visible and (not skins_open or selected == 5) else SubViewport.UPDATE_DISABLED

func buy_selected():
	if skins_open and selected != 5:
		return
	var item := Wallet.AZURE_CLASSIC if skins_open else selected
	if Wallet.owns(item):
		return
	Wallet.buy(item)
	refresh()
	if Wallet.owns(item):
		purchased.emit()

func refresh():
	Wallet.load_wallet()
	close_button.text = Prefs.phrase("Close","Tutup","閉じる")
	balance_label.text = "%d PP" % Wallet.balance
	mode_buttons[int(skins_open)].set_pressed_no_signal(true)
	mode_buttons[int(not skins_open)].set_pressed_no_signal(false)
	team_buttons[int(killers_open)].set_pressed_no_signal(true)
	team_buttons[int(not killers_open)].set_pressed_no_signal(false)
	for button in characters.get_children():
		button.set_pressed_no_signal(button.get_meta("character_id")==selected)
	character_title.text = Roster.PROFILES[selected].resource_name
	var classic := skins_open and selected == 5
	if classic: character_title.text = "Azure   /   Classic"
	preview.get_parent().visible = not skins_open or classic
	skin_message.visible = skins_open and not classic
	skin_message.text = Prefs.phrase("No skins available for this character.","Belum ada skin untuk karakter ini.","このキャラクターのスキンはまだありません。")
	buy_button.visible = not skins_open or classic
	var item := Wallet.AZURE_CLASSIC if classic else selected
	var owned := Wallet.owns(item)
	var price: int = Wallet.PRICES.get(item,0)
	buy_button.disabled = owned or Wallet.balance < price
	buy_button.tooltip_text = Prefs.phrase("Not enough points","Poin belum cukup","ポイント不足") if not owned and buy_button.disabled else ""
	buy_button.text = Prefs.phrase("Owned","Sudah dimiliki","購入済み") if owned else "%s   ·   %d PP" % [Prefs.phrase("Buy","Beli","購入"),price]
	if classic and not Wallet.owns(5):
		buy_button.text += Prefs.phrase("  •  Requires Azure to equip","  •  Perlu Azure untuk dipakai","  •  装備にはAzureが必要")
	update_preview_rendering()

func _input(event: InputEvent):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hide()
