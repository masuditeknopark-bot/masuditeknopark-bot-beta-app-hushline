extends CanvasLayer

signal chosen(custom: bool)
var overlay := ColorRect.new()
var panel := VBoxContainer.new()

func _ready():
	layer = 45
	hide()

	overlay.color = Color("070711ed")
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(panel)
	panel.add_theme_constant_override("separation",14)
	build_options()

func build_options():
	title("PRACTICE")
	option("Custom Practice",select.bind(true),true)
	option("Default Practice",select.bind(false))
	option("Minigame",open_modes)
	option("Back",hide)
	build_modes()

func select(custom: bool):
	hide()
	chosen.emit(custom)

func title(value: String) -> Label:
	var label := Label.new()
	panel.add_child(label)
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",26)
	return label

func option(value: String, action: Callable, accent := false, parent: Control = null) -> Button:
	var button := Button.new()
	(parent if parent else panel).add_child(button)
	button.text = value
	button.custom_minimum_size = Vector2(270 if parent else 440,58)
	button.add_theme_font_size_override("font_size",20)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("be2446" if accent else "1e1d2b")
		if state in ["pressed","hover"]:
			style.bg_color = style.bg_color.lightened(.16)
		style.set_corner_radius_all(6)
		style.set_border_width_all(1)
		style.border_color = Color("ff7389" if accent else "514958")
		if state == "focus": style.draw_center = false
		button.add_theme_stylebox_override(state,style)
	button.pressed.connect(action)
	return button

signal minigame(mode: int)
var submenu: VBoxContainer

func open_modes():
	panel.hide()
	submenu.show()

func back_to_practice():
	submenu.hide()
	panel.show()

func launch(mode: int):
	hide()
	back_to_practice()
	minigame.emit(mode)

func build_modes():
	submenu = VBoxContainer.new()
	panel.get_parent().add_child(submenu)
	submenu.add_theme_constant_override("separation",14)
	var heading := title("MINIGAME")
	heading.reparent(submenu)
	for i in 3:
		var row := option(["Double Trouble     /     03:00","One Bounce     /     01:00","Hot Potato     /     02:30"][i],launch.bind(i+1),false,submenu)
		row.custom_minimum_size = Vector2(530,84)
		row.text += "\n"+["2 Killers   •   8 Survivors","8 Killers   •   1 Survivor   •   555 HP","8 Survivors   •   Oper kentang sebelum meledak"][i]
		row.add_theme_color_override("font_color",[Color("ff95a8"),Color("88ddff"),Color("ffce77")][i])
	var juggernaut := option("Juggernaut     /     03:25\n1 Killer   •   2000 HP   •   8 Survivors + M1",launch.bind(4),false,submenu)
	juggernaut.custom_minimum_size = Vector2(530,84)
	juggernaut.add_theme_color_override("font_color",Color("90e6c6"))
	option("Back",back_to_practice,true,submenu)
	submenu.hide()
