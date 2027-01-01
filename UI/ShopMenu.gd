extends CanvasLayer

var close_button := Button.new()
var camera := Camera3D.new()

signal purchased
signal equipped(character: int, skin: int)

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
var cards := GridContainer.new()
var skin_id := 0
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
	frame.anchor_left = .07
	frame.anchor_right = .93
	frame.anchor_top = .045
	frame.anchor_bottom = .955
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
	close_button.add_theme_stylebox_override("normal",surface(Color("232c3a"),Color("425065")))
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation",16)
	panel.add_child(columns)
	var sidebar := VBoxContainer.new()
	sidebar.add_theme_constant_override("separation",10)
	columns.add_child(sidebar)
	var teams := HBoxContainer.new()
	sidebar.add_child(teams)
	team_buttons = [
		tab(teams,"Survivors",Color("ead998"),func(): select_team(false)),
		tab(teams,"Killers",Color("ead998"),func(): select_team(true))
	]
	for team in team_buttons:
		team.custom_minimum_size.x = 118
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sidebar.add_child(scroll)
	characters.add_theme_constant_override("separation",8)
	characters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(characters)
	var catalog := PanelContainer.new()
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog.add_theme_stylebox_override("panel",surface(Color("111e21"),Color("395d54")))
	columns.add_child(catalog)
	catalog.add_child(details)
	details.add_theme_constant_override("separation",10)
	character_title.add_theme_color_override("font_color",MINT)
	character_title.add_theme_font_size_override("font_size",24)
	details.add_child(character_title)
	setup_preview()
	cards.columns = 3
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("h_separation",10)
	cards.add_theme_constant_override("v_separation",10)
	details.add_child(cards)
	buy_button.custom_minimum_size.y = 52
	buy_button.add_theme_font_size_override("font_size",19)
	buy_button.add_theme_color_override("font_color",Color("102420"))
	buy_button.add_theme_color_override("font_disabled_color",Color("c1ccd9"))
	buy_button.add_theme_stylebox_override("normal",surface(MINT,MINT))
	buy_button.add_theme_stylebox_override("disabled",surface(Color("25313e"),Color("405368")))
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
	button.add_theme_stylebox_override("normal",surface(Color("1a202c"),Color("30384b")))
	for state in ["pressed","hover_pressed"]:
		button.add_theme_stylebox_override(state,surface(Color("243447"),accent))
		button.add_theme_color_override("font_"+state+"_color",accent)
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
	for card in cards.get_children():
		# Detach meshes before their viewport releases the material overrides.
		for part in card.find_children("*","MeshInstance3D",true,false):
			part.mesh = null
		cards.remove_child(card)
		card.queue_free()
	if skins_open:
		var extras: Array = Wallet.EXTRA_SKINS.get(selected,[])
		cards.columns = 2 if extras.size() in [0,2] else 3
		skin_id = 1 if extras.is_empty() else 3
		var colors := {0:["492039"],1:["543064","7a354e"],2:["12352a","204037","5b1d34","413447"],
			3:["334755","384866"],4:["633427","754327","345036"],5:["493165","844321"],6:["322451","39404c","53432d","275170"],8:["473359"]}
		var palette: Array = colors.get(selected,[])
		for i in extras.size():
			var color := Color(palette[i]) if i < palette.size() else Color("304459")
			add_card(profile,i+3,extras[i],color)
		add_card(profile,1,"Ice",Color("21546b"))
		add_card(profile,2,"Dusk",Color("653435"))
		refresh()
		return
	model = load(profile.get_meta("model")).new()
	preview.add_child(model)
	model.dress(profile)
	model.rotation.y = -.32
	var height := float(profile.get_meta("visual_height",2.05))
	camera.position.y = height*.5+.45
	camera.look_at(Vector3.UP*height*.5)
	camera.size = height*1.26
	refresh()

func add_card(profile: Resource, index: int, caption: String, backdrop: Color):
	var card := Button.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 154
	card.set_meta("skin",index)
	card.toggle_mode = true
	card.clip_contents = true
	cards.add_child(card)
	for state in ["normal","hover","pressed","hover_pressed"]:
		var active: bool = state.contains("pressed")
		var style := surface(backdrop,AMBER if active else backdrop.lightened(.23))
		style.set_border_width_all(3 if active else 1)
		card.add_theme_stylebox_override(state,style)
	card.pressed.connect(func():
		skin_id = index
		refresh())
	var viewport := SubViewport.new()
	viewport.size = Vector2i(380,320)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if selected == 2 and index == 3 else SubViewport.UPDATE_ONCE
	card.add_child(viewport)
	var portrait := Camera3D.new()
	portrait.environment = preview.get_child(0).environment.duplicate()
	portrait.environment.background_color = backdrop
	portrait.environment.ambient_light_energy = .85
	portrait.projection = Camera3D.PROJECTION_ORTHOGONAL
	var height := float(profile.get_meta("visual_height",2.05))
	portrait.size = height*(1.48 if selected in [1,5] else (1.37 if selected == 2 else 1.27))
	portrait.position = Vector3(0,height*.55,6)
	viewport.add_child(portrait)
	viewport.add_child(preview.get_child(2).duplicate())
	var actor = load(profile.get_meta("model")).new()
	viewport.add_child(actor)
	actor.dress(profile)
	actor.apply_skin(index)
	actor.rotation.y = -.22
	if selected == 2 and index == 3:
		actor.rotation.y = 0
		portrait.size = 2.85
		portrait.position.y = 1.08
	var image := TextureRect.new()
	image.texture = viewport.get_texture()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.offset_left = 6
	image.offset_right = -6
	image.offset_top = 6
	image.offset_bottom = -40
	var strip := ColorRect.new()
	strip.color = backdrop.darkened(.62)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_left = 4
	strip.offset_right = -4
	strip.offset_top = -40
	strip.offset_bottom = -4
	var label := Label.new()
	label.name = "Label"
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",18)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	card.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -40
	label.offset_bottom = -4
	var price := Label.new()
	price.name = "Price"
	price.add_theme_color_override("font_color",AMBER)
	var badge := surface(Color("0e1524ef"),Color("675139"))
	badge.set_content_margin_all(5)
	price.add_theme_stylebox_override("normal",badge)
	price.add_theme_font_size_override("font_size",15)
	price.position = Vector2(9,9)
	card.add_child(price)

func update_preview_rendering():
	preview.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if visible and not skins_open else SubViewport.UPDATE_DISABLED

func shop_item(index: int) -> int:
	if skins_open and index == 3:
		if selected == 1: return Wallet.WHIMISCAL
		if selected == 5: return Wallet.AZURE_CLASSIC
	return selected

func buy_selected():
	var item := shop_item(skin_id)
	if skins_open and (skin_id != 3 or Wallet.owns(item)):
		if Wallet.owns(selected):
			equipped.emit(selected,skin_id)
			hide()
		return
	if Wallet.owns(item):
		return
	Wallet.buy(item)
	refresh()
	if Wallet.owns(item):
		purchased.emit()

func refresh():
	Wallet.load_wallet()
	close_button.text = Prefs.phrase("Close","Tutup","閉じる")
	balance_label.text = "∞ PP" if Wallet.infinite else "%d PP" % Wallet.balance
	mode_buttons[int(skins_open)].set_pressed_no_signal(true)
	mode_buttons[int(not skins_open)].set_pressed_no_signal(false)
	team_buttons[int(killers_open)].set_pressed_no_signal(true)
	team_buttons[int(not killers_open)].set_pressed_no_signal(false)
	for button in characters.get_children():
		button.set_pressed_no_signal(button.get_meta("character_id")==selected)
	character_title.text = Roster.PROFILES[selected].resource_name
	var item := shop_item(skin_id)
	preview.get_parent().visible = not skins_open
	cards.visible = skins_open
	for card in cards.get_children():
		var id: int = card.get_meta("skin")
		card.set_pressed_no_signal(id == skin_id)
		var product := shop_item(id)
		var price_tag := card.get_node("Price") as Label
		price_tag.visible = product != selected and not Wallet.owns(product)
		if price_tag.visible:
			price_tag.text = "%d PP" % Wallet.PRICES[product]
		if id == skin_id:
			character_title.text += "   /   " + card.get_node("Label").text
	var owned := Wallet.owns(item)
	var price: int = Wallet.PRICES.get(item,0)
	buy_button.disabled = owned or (not Wallet.infinite and Wallet.balance < price)
	buy_button.tooltip_text = Prefs.phrase("Not enough points","Poin belum cukup","ポイント不足") if not owned and buy_button.disabled else ""
	buy_button.text = Prefs.phrase("Owned","Sudah dimiliki","購入済み") if owned else "%s   ·   %d PP" % [Prefs.phrase("Buy","Beli","購入"),price]
	if skins_open and (item == selected or owned):
		buy_button.disabled = not Wallet.owns(selected)
		buy_button.text = Prefs.phrase("Unlock character first","Buka karakter dahulu","キャラクター未購入") if buy_button.disabled else Prefs.phrase("Equip","Pakai","装備")
		buy_button.tooltip_text = ""
	elif item == Wallet.AZURE_CLASSIC and not Wallet.owns(5):
		buy_button.text += Prefs.phrase("  •  Requires Azure to equip","  •  Perlu Azure untuk dipakai","  •  装備にはAzureが必要")
	update_preview_rendering()

func _input(event: InputEvent):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hide()
