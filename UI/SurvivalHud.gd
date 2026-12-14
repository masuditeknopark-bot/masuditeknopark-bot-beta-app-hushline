extends Control

var timer := Label.new()
var hp := Label.new()
var condition_label := Label.new()
var meter := ProgressBar.new()
var energy := ProgressBar.new()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var header := VBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(header)
	header.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	header.position += Vector2(-130,18)
	header.custom_minimum_size.x = 260
	for label in [timer,hp,condition_label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color",Color("091519"))
		label.add_theme_constant_override("outline_size",8)
		header.add_child(label)
	timer.add_theme_font_size_override("font_size",34)
	hp.add_theme_font_size_override("font_size",21)
	condition_label.modulate = Color("b1f0be")
	condition_label.hide()
	meter.max_value = 100
	meter.show_percentage = false
	meter.custom_minimum_size.y = 7
	var empty := StyleBoxFlat.new()
	empty.bg_color = Color("141d22")
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("9cd4b0")
	meter.add_theme_stylebox_override("background",empty)
	meter.add_theme_stylebox_override("fill",fill)
	header.add_child(meter)
	energy.show_percentage = false
	energy.custom_minimum_size.y = 6
	var amber := StyleBoxFlat.new()
	amber.bg_color = Color("e6b768")
	energy.add_theme_stylebox_override("background",empty)
	energy.add_theme_stylebox_override("fill",amber)
	header.add_child(energy)

func show_remaining_targets(count: int):
	hp.text = "%d target tersisa" % count
	meter.hide()

func show_clock(seconds: int):
	timer.text = "%02d:%02d" % [floori(seconds/60.0),seconds%60]

func show_health(current: int, maximum: int):
	hp.text = "HP  %d / %d" % [current,maximum]
	meter.max_value = maximum
	meter.value = current
	hp.modulate = Color("ffa59a") if current <= 25 else Color.WHITE

func show_status(slowed: bool, hidden: bool, burning: bool, stunned := false):
	var marks := PackedStringArray()
	if stunned:
		marks.append("STUN")
	if hidden:
		marks.append("MENGHILANG")
	if slowed:
		marks.append("MELAMBAT")
	if burning:
		marks.append("TERBAKAR")
	condition_label.visible = not marks.is_empty()
	condition_label.text = "  •  ".join(marks)

func show_stamina(points: float, boosted: bool):
	energy.value = 100.0 if boosted else points
	energy.modulate = Color("baff99") if boosted else Color.WHITE
