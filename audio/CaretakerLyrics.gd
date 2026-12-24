extends Label

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	anchor_left = 0.24
	anchor_right = 0.76
	anchor_top = 0.75
	anchor_bottom = 0.91
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", 29)
	add_theme_constant_override("outline_size", 9)
	add_theme_color_override("font_outline_color", Color("031510"))
	add_theme_color_override("font_color", Color("e2fff3"))
	add_theme_constant_override("shadow_offset_y", 3)
	add_theme_color_override("font_shadow_color", Color.BLACK)

func show_time(seconds: float):
	for cue in CUES:
		if seconds >= cue[0] and seconds < cue[1]:
			text = cue[2]
			modulate.a = clampf(minf(seconds-cue[0],cue[1]-seconds)*12.0,0,1)
			show()
			return
	hide()

const CUES := [
	[12.05, 14.65, "Somebody get me through\nthis nightmare"],
	[14.65, 17.75, "I can't control myself"],
	[47.1, 50.1, "Somebody get me through\nthis nightmare"],
	[50.1, 53.48, "I can't control myself"],
	[53.48, 55.6, "So what if you can see"],
	[55.6, 57.65, "the darkest side of me?"],
	[57.65, 59.3, "No one would ever change"],
	[59.3, 62.55, "this animal I have become"],
	[62.55, 63.88, "Help me believe"],
	[63.88, 65.83, "it's not the real me"],
	[65.83, 67.48, "Somebody help me tame"],
	[67.48, 69.86, "this animal"],
	[69.86, 72.04, "So what if you can see"],
	[72.04, 74.06, "the darkest side of me?"],
	[74.06, 75.71, "No one would ever change"],
	[75.71, 78.96, "this animal I have become"],
	[78.96, 80.29, "Help me believe"],
	[80.29, 82.24, "it's not the real me"],
	[82.24, 83.89, "Somebody help me tame"],
	[83.89, 87.9, "this animal I have become"],
]
