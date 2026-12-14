extends Control

signal turned(delta: Vector2)
var stick := Vector2.ZERO
var low := false
var fast := false
var cast := false
var colacast := false
var shiftlock := false
var survivor_labels := PackedStringArray()
var cola_cooldown := 0:
	set(value):
		if value != cola_cooldown:
			cola_cooldown = value
			queue_redraw()

func configure_survivor(labels: PackedStringArray):
	survivor_labels = labels
	queue_redraw()

func cola_center() -> Vector2:
	return size-Vector2(118,447)

func lock_area() -> Rect2:
	return Rect2(30,28,170,58)
var ghostcast := false
var ghost_cooldown := -1:
	set(value):
		if ghost_cooldown != value:
			ghost_cooldown = value
			queue_redraw()
var glitch_samples: Array[Vector2] = []
var glitch_phase := 0.0
var can_crouch := true
var killer_labels := PackedStringArray()
var killer_requests: Array[int] = []
var killer_cd := PackedInt32Array()
var portal_count := -1
var cooldown := -1:
	set(value):
		if cooldown != value:
			cooldown = value
			queue_redraw()

func ghost_center() -> Vector2:
	return size-Vector2(281,290)

func movement() -> Vector2:
	var keyboard := Input.get_vector("left","right","forward","back")
	return stick if stick.length_squared() > keyboard.length_squared() else keyboard

func play_glitch(duration: float, coverage: float):
	glitch_samples.append(Vector2(duration,coverage))
	queue_redraw()

func _process(delta: float):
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

func skill_center() -> Vector2:
	return size-Vector2(118,290)

var fingers := {}

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func configure_killer(labels: PackedStringArray):
	killer_labels = labels
	killer_cd.resize(labels.size())
	can_crouch = false
	queue_redraw()

func killer_center(index: int) -> Vector2:
	return size-Vector2(118+(index%2)*163,290+(index >> 1)*157)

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
	return Vector2(155,size.y-155)

func _draw():
	draw_glitch()
	var ink := Color("e1eee8")
	draw_rect(lock_area(),Color("147b76dc") if shiftlock else Color("101923cc"))
	draw_string(ThemeDB.fallback_font,Vector2(46,65),"V / SHIFT LOCK",HORIZONTAL_ALIGNMENT_LEFT,-1,19,ink)
	if survivor_labels.size()>2:
		var point := cola_center()
		draw_circle(point,70,Color("926224dd") if cola_cooldown==0 else Color("111b27ee"))
		draw_arc(point,70,0,TAU,48,ink,2,true)
		draw_string(ThemeDB.fallback_font,point+Vector2(-65,0),survivor_labels[2],HORIZONTAL_ALIGNMENT_CENTER,130,16,ink)
		draw_string(ThemeDB.fallback_font,point+Vector2(-65,24),"E" if cola_cooldown==0 else "%d dtk"%cola_cooldown,HORIZONTAL_ALIGNMENT_CENTER,130,18,ink)
	draw_circle(center(),101,Color("10192388"))
	draw_arc(center(),101,0,TAU,48,ink,2,true)
	draw_circle(center()+stick*76,33,Color("dcefe9bc"))
	if cooldown >= 0:
		var center_skill := skill_center()
		draw_circle(center_skill,73,Color("147b76dc") if cooldown == 0 else Color("111b27da"))
		draw_arc(center_skill,73,0,TAU,48,ink,2,true)
		var caption := ("Q / "+survivor_labels[0]) if cooldown == 0 and not survivor_labels.is_empty() else "%d dtk" % cooldown
		draw_string(ThemeDB.fallback_font,center_skill+Vector2(-70,8),caption,HORIZONTAL_ALIGNMENT_CENTER,140,22,ink)
	if ghost_cooldown >= 0:
		var ghost_button := ghost_center()
		draw_circle(ghost_button,73,Color("5b477ee8") if ghost_cooldown==0 else Color("111b27ee"))
		draw_arc(ghost_button,73,0,TAU,48,ink,2,true)
		draw_string(ThemeDB.fallback_font,ghost_button+Vector2(-68,0),survivor_labels[1] if survivor_labels.size()>1 else "",HORIZONTAL_ALIGNMENT_CENTER,136,16,ink)
		var ghost_hint := "G" if ghost_cooldown==0 else "%d dtk" % ghost_cooldown
		draw_string(ThemeDB.fallback_font,ghost_button+Vector2(-68,25),ghost_hint,HORIZONTAL_ALIGNMENT_CENTER,136,19,ink)
	for i in killer_labels.size():
		var position_skill := killer_center(i)
		draw_circle(position_skill,70,Color("733e26ed") if killer_cd[i]==0 else Color("111b27ee"))
		draw_arc(position_skill,70,0,TAU,48,ink,2,true)
		draw_string(ThemeDB.fallback_font,position_skill+Vector2(-67,0),killer_labels[i],HORIZONTAL_ALIGNMENT_CENTER,134,15,ink)
		var hint := "%d" % (i+1) if killer_cd[i]==0 else "%d dtk" % killer_cd[i]
		if i == 3 and portal_count >= 0:
			hint = "%d/4   •   %s" % [portal_count,hint]
		draw_string(ThemeDB.fallback_font,position_skill+Vector2(-67,29),hint,HORIZONTAL_ALIGNMENT_CENTER,134,19,ink)
	for i in (2 if can_crouch else 1):
		var p := size-Vector2(118+i*163,123)
		draw_circle(p,73,Color("a53e26cc") if (fast if i==0 else low) else Color("101923bb"))
		draw_arc(p,73,0,TAU,48,ink,2,true)
		draw_string(ThemeDB.fallback_font,p+Vector2(-70,8),"LARI" if i==0 else "JONGKOK",HORIZONTAL_ALIGNMENT_CENTER,140,22,ink)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_V:
			shiftlock = not shiftlock
			queue_redraw()
		if e.keycode == KEY_E:
			colacast = survivor_labels.size()>2 and cola_cooldown==0
		if e.keycode == KEY_Q:
			cast = cooldown == 0
		if e.keycode == KEY_G:
			ghostcast = ghost_cooldown == 0
		var slot: int = e.keycode-KEY_1
		if slot >= 0 and slot < killer_labels.size():
			killer_requests.append(slot)
	if e is InputEventScreenTouch:
		if not e.pressed:
			if fingers.get(e.index) == "move":
				stick = Vector2.ZERO
			fingers.erase(e.index)
		elif lock_area().has_point(e.position):
			shiftlock = not shiftlock
		elif survivor_labels.size()>2 and e.position.distance_to(cola_center())<70:
			colacast = cola_cooldown==0
		elif press_killer(e.position):
			return
		elif ghost_cooldown >= 0 and e.position.distance_to(ghost_center()) < 73:
			ghostcast = ghost_cooldown == 0
		elif cooldown >= 0 and e.position.distance_to(skill_center()) < 73:
			cast = cooldown == 0
		elif e.position.distance_to(size-Vector2(118,123)) < 73:
			fast = not fast
			low = false
		elif can_crouch and e.position.distance_to(size-Vector2(281,123)) < 73:
			low = not low
			fast = false
		elif e.position.distance_to(center()) < 125 and not fingers.values().has("move"):
			fingers[e.index] = "move"
			stick = ((e.position-center())/76).limit_length()
		else:
			fingers[e.index] = "look"
		queue_redraw()
	elif e is InputEventScreenDrag:
		if fingers.get(e.index) == "move":
			stick = ((e.position-center())/76).limit_length()
			queue_redraw()
		elif fingers.get(e.index) == "look":
			turned.emit(e.relative)

func press_killer(location: Vector2) -> bool:
	for i in killer_labels.size():
		if location.distance_to(killer_center(i)) < 70:
			killer_requests.append(i)
			return true
	return false
