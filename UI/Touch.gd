extends Control

signal turned(delta: Vector2)
var stick := Vector2.ZERO
var low := false
var fast := false
var cast := false
var can_crouch := true
var killer_labels := PackedStringArray()
var killer_requests: Array[int] = []
var killer_cd := PackedInt32Array()
var cooldown := -1:
	set(value):
		if cooldown != value:
			cooldown = value
			queue_redraw()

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

func center() -> Vector2:
	return Vector2(155,size.y-155)

func _draw():
	var ink := Color("e1eee8")
	draw_circle(center(),101,Color("10192388"))
	draw_arc(center(),101,0,TAU,48,ink,2,true)
	draw_circle(center()+stick*76,33,Color("dcefe9bc"))
	if cooldown >= 0:
		var center_skill := skill_center()
		draw_circle(center_skill,73,Color("147b76dc") if cooldown == 0 else Color("111b27da"))
		draw_arc(center_skill,73,0,TAU,48,ink,2,true)
		var caption := "Q  /  TIPU" if cooldown == 0 else "%d dtk" % cooldown
		draw_string(ThemeDB.fallback_font,center_skill+Vector2(-70,8),caption,HORIZONTAL_ALIGNMENT_CENTER,140,22,ink)
	for i in killer_labels.size():
		var position_skill := killer_center(i)
		draw_circle(position_skill,70,Color("733e26ed") if killer_cd[i]==0 else Color("111b27ee"))
		draw_arc(position_skill,70,0,TAU,48,ink,2,true)
		draw_string(ThemeDB.fallback_font,position_skill+Vector2(-67,0),killer_labels[i],HORIZONTAL_ALIGNMENT_CENTER,134,17,ink)
		var hint := "%d" % (i+1) if killer_cd[i]==0 else "%d dtk" % killer_cd[i]
		draw_string(ThemeDB.fallback_font,position_skill+Vector2(-67,29),hint,HORIZONTAL_ALIGNMENT_CENTER,134,19,ink)
	for i in (2 if can_crouch else 1):
		var p := size-Vector2(118+i*163,123)
		draw_circle(p,73,Color("a53e26cc") if (fast if i==0 else low) else Color("101923bb"))
		draw_arc(p,73,0,TAU,48,ink,2,true)
		draw_string(ThemeDB.fallback_font,p+Vector2(-70,8),"LARI" if i==0 else "JONGKOK",HORIZONTAL_ALIGNMENT_CENTER,140,22,ink)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_Q:
			cast = cooldown == 0
		var slot: int = e.keycode-KEY_1
		if slot >= 0 and slot < killer_labels.size():
			killer_requests.append(slot)
	if e is InputEventScreenTouch:
		if not e.pressed:
			if fingers.get(e.index) == "move":
				stick = Vector2.ZERO
			fingers.erase(e.index)
		elif press_killer(e.position):
			return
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
