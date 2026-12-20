extends CanvasLayer

var status := Label.new()
var bar := ProgressBar.new()

func _ready():
	var background := ColorRect.new()
	background.color = Color("0c0910")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	background.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	center.add_child(box)
	var logo := preload("res://lobby/Wordmark.gd").new()
	logo.loading = true
	box.add_child(logo)
	bar.custom_minimum_size = Vector2(448,6)
	bar.show_percentage = false
	for key in ["background","fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("392431") if key=="background" else Color("ff475c")
		bar.add_theme_stylebox_override(key,style)
	box.add_child(bar)
	status.add_theme_color_override("font_color",Color("dbc2c4"))
	box.add_child(status)
	update_progress("Loading assets",0)

func update_progress(title: String, percent: float):
	bar.value = percent
	status.text = "%s   /   %d%%" % [title,percent]

func frame():
	if DisplayServer.get_name()=="headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw

func stage(title: String, percent: float):
	update_progress(title,percent)
	await frame()
	await get_tree().process_frame
