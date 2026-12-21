extends Control

const Prefs := preload("res://systems/GameSettings.gd")

var banner := Label.new()
var objective := Label.new()
var timer := Label.new()
var hp := Label.new()
var condition_label := Label.new()
var effects_label := Label.new()
var meter := ProgressBar.new()
var energy := ProgressBar.new()
var flash := ColorRect.new()
var blindness := ColorRect.new()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Same canvas as Touch. Keep ability buttons legible during blindness.
	add_child(blindness)
	add_child(flash)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.hide()
	blindness.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blindness.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blindness.z_index = -1
	blindness.hide()
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV - 0.5;
	float vignette = smoothstep(0.04, 0.32, length(uv));
	COLOR = vec4(0.014, 0.005, 0.018, (0.54 + vignette * 0.455) * COLOR.a);
}
"""
	var overlay := ShaderMaterial.new()
	overlay.shader = shader
	blindness.material = overlay
	var header := VBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(header)
	header.set_anchors_preset(Control.PRESET_CENTER_TOP)
	header.offset_left = -270
	header.offset_right = 270
	header.offset_top = 14
	header.add_theme_constant_override("separation",3)
	for label in [timer,banner,hp,condition_label,effects_label,objective]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color",Color("080910"))
		label.add_theme_constant_override("outline_size",7)
		label.add_theme_font_size_override("font_size",19)
		header.add_child(label)
	timer.add_theme_font_size_override("font_size",34)
	banner.add_theme_font_size_override("font_size",27)
	banner.modulate = Color("ffd3a0")
	hp.add_theme_font_size_override("font_size",21)
	condition_label.modulate = Color("ff9e91")
	condition_label.hide()
	effects_label.modulate = Color("b6f8e4")
	effects_label.hide()
	for bar in [meter,energy]:
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(252,8)
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var empty := StyleBoxFlat.new()
		empty.bg_color = Color("10111bf0")
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("8df2cf") if bar==meter else Color("ffbd74")
		bar.add_theme_stylebox_override("background",empty)
		bar.add_theme_stylebox_override("fill",fill)
		header.add_child(bar)
	header.move_child(meter,2)
	header.move_child(energy,3)

func show_remaining_targets(count: int):
	hp.text = Prefs.phrase("%d targets left","%d target tersisa","残り %d 人") % count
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
		marks.append("SAMAR 75%")
	if slowed:
		marks.append(Prefs.phrase("SLOWED","MELAMBAT","減速"))
	if burning:
		marks.append(Prefs.phrase("BURNING","TERBAKAR","炎上"))
	condition_label.visible = not marks.is_empty()
	condition_label.text = "  •  ".join(marks)

func show_stamina(points: float, boosted: bool, maximum := 100.0):
	energy.max_value = maximum
	energy.value = maximum if boosted else points
	energy.modulate = Color("baff99") if boosted else Color.WHITE

func show_effects(blind_left: float, casting_label: String, windup_left: float, status_text: String, darkness_left := 0.0, flash_left := 0.0):
	flash.visible = flash_left > 0
	flash.color = Color(1,1,1,.85*smoothstep(0,.55,flash_left))
	blindness.visible = blind_left > .00001 or darkness_left > .00001
	blindness.modulate.a = maxf(clampf(blind_left*5.0,0.0,1.0),.42*clampf(darkness_left*5.0,0.0,1.0))
	var marks := PackedStringArray()
	if blind_left > .00001:
		marks.append(Prefs.phrase("BLIND","BUTA","目くらまし"))
	if darkness_left > .00001:
		marks.append("DARKNESS I")
	if not casting_label.is_empty() and windup_left>0:
		marks.append("%s  %.1f dtk" % [casting_label,windup_left])
	if not status_text.is_empty():
		marks.append(status_text)
	effects_label.text = "  •  ".join(marks)
	effects_label.visible = not marks.is_empty()
