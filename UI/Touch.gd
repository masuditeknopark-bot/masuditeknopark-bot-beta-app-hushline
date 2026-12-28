extends Control

signal turned(delta: Vector2)

const Prefs := preload("res://systems/GameSettings.gd")
const HOTKEYS := [KEY_Q,KEY_G,KEY_E,KEY_R]
const INK := Color("f4efe9")
const ACCENT := Color("ff777d")
const MINT := Color("94f4dc")

var juggernaut_m1 := false
var punch_requested := false
var punch_seconds := 0
var stick := Vector2.ZERO
var low := false
var fast := false
var cast := false
var ghostcast := false
var colacast := false
var fourthcast := false
var shiftlock := false
var can_crouch := true
var mirrored := false
var button_scale := 1.0
var fingers := {}
var glitch_samples: Array[Vector2] = []
var glitch_phase := 0.0
var killer_labels := PackedStringArray()
var killer_requests: Array[int] = []
var killer_cd := PackedInt32Array()
var survivor_labels := PackedStringArray()
var portal_count := -1
var cooldown := -1:
	set(value):
		if value != cooldown:
			cooldown = value
			queue_redraw()
var ghost_cooldown := -1:
	set(value):
		if value != ghost_cooldown:
			ghost_cooldown = value
			queue_redraw()
var cola_cooldown := 0:
	set(value):
		if value != cola_cooldown:
			cola_cooldown = value
			queue_redraw()
var fourth_cooldown := 0:
	set(value):
		if value != fourth_cooldown:
			fourth_cooldown = value
			queue_redraw()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shiftlock = bool(Prefs.value("shiftlock"))
	mirrored = int(Prefs.value("layout")) == 1
	button_scale = clampf(float(Prefs.value("button_size")),.8,1.1)

func configure_survivor(labels: PackedStringArray):
	survivor_labels = labels
	queue_redraw()

func configure_killer(labels: PackedStringArray):
	killer_labels = labels
	killer_cd.resize(labels.size())
	can_crouch = false
	queue_redraw()

func take_killer_requests() -> Array[int]:
	var requests: Array[int] = killer_requests.duplicate()
	killer_requests.clear()
	return requests

func show_cooldowns(cooldowns: PackedFloat32Array):
	for i in cooldowns.size():
		var seconds := ceili(cooldowns[i])
		if seconds != killer_cd[i]:
			killer_cd[i] = seconds
			queue_redraw()

func show_portals(count: int):
	if portal_count != count:
		portal_count = count
		queue_redraw()

func center() -> Vector2:
	return control_point(Vector2(155,size.y-155))

func control_point(point: Vector2) -> Vector2:
	return Vector2(size.x-point.x,point.y) if mirrored else point

func movement_button(index: int) -> Vector2:
	return control_point(size-Vector2(118+index*163,123))

func lock_area() -> Rect2:
	return Rect2(30,28,187,58)

func killer_center(index: int) -> Vector2:
	if index >= 4:
		return control_point(size-Vector2(281+(index-4)*163,123))
	return control_point(size-Vector2(118+(index%2)*163,290+(index >> 1)*157))

func punch_center() -> Vector2:
	return control_point(size-Vector2(470,185))

func skill_center() -> Vector2:
	return killer_center(0)

func ghost_center() -> Vector2:
	return killer_center(1)

func cola_center() -> Vector2:
	return killer_center(2)

func fourth_center() -> Vector2:
	return killer_center(3)

# Ignore drift around the stick center, retaining full tilt at 76 pixels.
func touch_axis(point: Vector2) -> Vector2:
	var offset := point-center()
	var strength := clampf((offset.length()-8.0)/68.0,0,1)
	return offset.normalized()*strength

func sprint_pressed() -> bool:
	return fast or Input.is_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_F)

func crouch_pressed() -> bool:
	return can_crouch and (low or Input.is_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C))

func movement() -> Vector2:
	var keyboard := Input.get_vector("left","right","forward","back")
	return stick if stick.length_squared() > keyboard.length_squared() else keyboard

func play_glitch(duration: float, coverage: float):
	glitch_samples.append(Vector2(duration,coverage))
	queue_redraw()

func _process(delta: float):
	if is_processing_input() and is_visible_in_tree():
		var aim := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		if aim != Vector2.ZERO:
			turned.emit(aim * 420.0 * delta)
	if glitch_samples.is_empty():
		return
	glitch_phase += delta
	for i in range(glitch_samples.size()-1,-1,-1):
		glitch_samples[i].x -= delta
		if glitch_samples[i].x <= .00001:
			glitch_samples.remove_at(i)
	queue_redraw()

func draw_glitch():
	var coverage := 0.0
	for sample in glitch_samples:
		coverage = maxf(coverage,sample.y)
	if coverage == 0:
		return
	var width := size.x*coverage
	draw_rect(Rect2(0,0,width,size.y),Color("116444aa"))
	for band in 8:
		var row := fposmod(band*.138+glitch_phase*.37,1.0)*size.y
		var edge := width*(.35+fposmod(band*.273+glitch_phase*.19,.63))
		draw_rect(Rect2(0,row,edge,4.0+(band%3)*3.0),Color("71e89587"))

func _caption(point: Vector2, caption: String, points: int, ink: Color):
	var font := ThemeDB.fallback_font
	while points>12 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>125:
		points -= 1
	draw_string(font,point-Vector2(65,0),caption,HORIZONTAL_ALIGNMENT_CENTER,130,points,ink)

func _skill(index: int, caption: String, key: String, seconds: int):
	var point := punch_center() if index == -1 else killer_center(index)
	var ink := MINT if can_crouch else ACCENT
	var fill := Color("0f292bd5") if can_crouch else Color("37111ad9")
	if seconds>0:
		ink = Color("b4b9c6")
		fill = Color("0b0f19df")
	draw_circle(point,70*button_scale,fill)
	draw_arc(point,70*button_scale,0,TAU,48,Color(ink,.55),2,true)
	draw_arc(point,66*button_scale,-PI*.68,-PI*.32,16,ink,3,true)
	var words := caption.split(" ")
	if words.size()==2:
		_caption(point-Vector2(0,17),words[0],18,INK)
		_caption(point+Vector2(0,4),words[1],18,INK)
	else:
		_caption(point-Vector2(0,3),caption,19,INK)
	var hint := Prefs.phrase("%d s","%d dtk","%d 秒") % seconds if seconds>0 else key
	if index==3 and portal_count>=0:
		hint = "%d/4  •  %s" % [portal_count,hint]
	_caption(point+Vector2(0,32),hint,20,ink)

func _draw():
	draw_glitch()
	draw_rect(lock_area(),Color("194a46ec") if shiftlock else Color("0f111ade"))
	draw_rect(Rect2(30,28,4,58),MINT if shiftlock else Color("b4b9c6"))
	draw_string(ThemeDB.fallback_font,Vector2(49,64),"V   SHIFT LOCK",HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
	draw_circle(Vector2(195,57),6,MINT if shiftlock else Color("69737a"))
	if shiftlock:
		draw_circle(size*.5,5,Color("04060abb"))
		draw_circle(size*.5,3,INK)
	draw_circle(center(),101,Color("0a0e1966"))
	draw_arc(center(),101,0,TAU,48,Color(INK,.55),2,true)
	for i in 4:
		var dir := Vector2.RIGHT.rotated(PI*.5*i)
		draw_line(center()+dir*80,center()+dir*91,Color(INK,.75),4,true)
	draw_circle(center()+stick*76,33,Color("ebe7e0cf"))
	if juggernaut_m1:
		_skill(-1,"M1","F",punch_seconds)
	var cooldowns := [cooldown,ghost_cooldown,cola_cooldown,fourth_cooldown]
	for i in survivor_labels.size():
		_skill(i,survivor_labels[i],OS.get_keycode_string(HOTKEYS[i]),cooldowns[i])
	for i in killer_labels.size():
		if killer_labels[i].is_empty():
			continue
		_skill(i,killer_labels[i],str(i+1),killer_cd[i])
	for i in (2 if can_crouch else 1):
		var p := movement_button(i)
		var selected := fast if i==0 else low
		draw_circle(p,70*button_scale,Color("ac3545e0") if selected else Color("101521aa"))
		draw_arc(p,70*button_scale,0,TAU,48,INK if selected else Color(INK,.66),2,true)
		var label := Prefs.phrase("RUN","LARI","ダッシュ") if i==0 else Prefs.phrase("CROUCH","JONGKOK","しゃがむ")
		_caption(p+Vector2(0,7),label,21,INK)

func request_survivor(index: int):
	if index < 0 or index >= survivor_labels.size():
		return
	match index:
		0: cast = cooldown==0
		1: ghostcast = ghost_cooldown==0
		2: colacast = cola_cooldown==0
		3: fourthcast = fourth_cooldown==0

func reset_input():
	punch_requested = false
	fingers.clear()
	stick = Vector2.ZERO
	fast = false
	low = false
	cast = false
	ghostcast = false
	colacast = false
	fourthcast = false
	killer_requests.clear()
	queue_redraw()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset_input()

func request_slot(slot: int):
	if can_crouch:
		request_survivor(slot)
	elif slot >= 0 and slot < killer_labels.size() and not killer_labels[slot].is_empty():
		killer_requests.append(slot)

func _unhandled_input(event):
	if not is_processing_input() or not is_visible_in_tree() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and event.pressed and press_button(event.position):
			return
		if event.pressed and juggernaut_m1:
			punch_requested = true
		elif event.pressed and not can_crouch:
			request_slot(0)
	elif event is InputEventMouseMotion and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT or (can_crouch and event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			turned.emit(event.relative)

func press_button(point: Vector2) -> bool:
	if lock_area().has_point(point):
		shiftlock = not shiftlock
	elif press_skill(point):
		return true
	elif point.distance_to(movement_button(0)) < 73*button_scale:
		fast = not fast
		low = false
	elif can_crouch and point.distance_to(movement_button(1)) < 73*button_scale:
		low = not low
		fast = false
	else:
		return false
	queue_redraw()
	return true

func _input(e):
	if not is_visible_in_tree():
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var key = e.keycode if e.keycode != KEY_NONE else e.physical_keycode
		if juggernaut_m1 and key == KEY_F:
			punch_requested = true
		elif key == KEY_V:
			shiftlock = not shiftlock
			queue_redraw()
		elif key >= KEY_1 and key <= KEY_9:
			request_slot(key-KEY_1)
		elif can_crouch:
			request_survivor(HOTKEYS.find(key))
		if key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			get_viewport().set_input_as_handled()
	if e is InputEventScreenTouch:
		if not e.pressed or e.canceled:
			if fingers.get(e.index) == "move":
				stick = Vector2.ZERO
			fingers.erase(e.index)
		elif press_button(e.position):
			return
		elif e.position.distance_to(center()) < 125 and not fingers.values().has("move"):
			fingers[e.index] = "move"
			stick = touch_axis(e.position)
		elif not fingers.values().has("look"):
			fingers[e.index] = "look"
		queue_redraw()
	elif e is InputEventScreenDrag:
		if fingers.get(e.index) == "move":
			stick = touch_axis(e.position)
			queue_redraw()
		elif fingers.get(e.index) == "look":
			turned.emit(e.relative)

func press_skill(location: Vector2) -> bool:
	if juggernaut_m1 and location.distance_to(punch_center()) < 73*button_scale:
		punch_requested = true
		return true
	for i in maxi(killer_labels.size(),survivor_labels.size()):
		if location.distance_to(killer_center(i)) < 73*button_scale:
			request_slot(i)
			return true
	return false
