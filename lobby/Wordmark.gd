extends Control

var loading := false
var map_title := "NEW GLASS HOUSES"
const INK := Color("f6ebe3")
const BLOOD := Color("ff475c")

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(448,177)

func _draw():
	var font := ThemeDB.fallback_font
	for i in 3:
		var x := i*10
		draw_colored_polygon([Vector2(x,21),Vector2(x+7,21),Vector2(x+13,2),Vector2(x+6,2)],BLOOD)
	draw_string(font,Vector2(45,19),ProjectSettings.get_setting("hushline/update_name"),HORIZONTAL_ALIGNMENT_LEFT,290,17,BLOOD)
	var version := str(ProjectSettings.get_setting("application/config/version")).split("-")
	draw_string(font,Vector2(340,19),"%s %s" % [version[1].capitalize(),version[0]] if version.size() > 1 else version[0],HORIZONTAL_ALIGNMENT_RIGHT,108,15,Color("dbc2c4"))
	# Compact stencil letters fit the same footprint on every platform.
	var x := 0.0
	for letter in "HUSHLINE":
		var w := 18.0 if letter=="I" else 53.0
		var top := Vector2(x,41)
		var color := BLOOD if letter=="I" else INK
		if letter in "HULINE":
			draw_rect(Rect2(top,Vector2(17,90)),color)
		if letter in "HUN":
			draw_rect(Rect2(top+Vector2(w-17,0),Vector2(17,90)),color)
		if letter in "SE":
			draw_rect(Rect2(top,Vector2(w,16)),color)
		if letter in "ULSE":
			draw_rect(Rect2(top+Vector2(0,74),Vector2(w,16)),color)
		if letter in "HSE":
			draw_rect(Rect2(top+Vector2(0,37),Vector2(w-6 if letter=="E" else w,16)),color)
		if letter=="N":
			draw_colored_polygon([top,top+Vector2(17,0),top+Vector2(w,90),top+Vector2(w-17,90)],color)
		if letter=="S":
			draw_rect(Rect2(top,Vector2(17,48)),color)
			draw_rect(Rect2(top+Vector2(w-17,40),Vector2(17,50)),color)
		x += w+8
	if loading:
		return
	draw_string(font,Vector2(0,166),map_title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,INK)
	draw_line(Vector2(220,159),Vector2(369,159),Color("89525b"),1)
	draw_string(font,Vector2(380,166),"03:25",HORIZONTAL_ALIGNMENT_RIGHT,65,20,INK)
