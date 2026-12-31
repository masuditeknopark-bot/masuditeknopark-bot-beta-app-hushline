extends Control

signal solved
enum { DOTS, BLOBS, GEARS, LOCKS }
const Prefs := preload("res://systems/GameSettings.gd")
const Station := preload("res://gameplay/GeneratorStation.gd")
const MINT := Color("73efd1")
const INK := Color("edf6ff")
const MUTED := Color("aac1d6")
const GOLD := Color("ffbc70")
const HOLD_AREA := Rect2(-178,147,356,70)
const PANEL := Rect2(-237,-248,474,486)
const CLOSE := Rect2(172,-248,65,62)
var board := preload("res://UI/Numberlink.gd").new()
var active := false
var offered := false
var holding := false
var held := 0.
var pointer := -1
var prior_mode := Input.MOUSE_MODE_VISIBLE
var kind := -1
var layer := 0
var stock := 0
var needle := 0.
var target := 0.
var hits := 0
var spin := 0.
var direction := 1
var last_angle := 0.
var turning := false

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()

func cancel():
	if active: Input.mouse_mode = prior_mode
	active = false
	holding = false
	held = 0.
	pointer = -1
	offered = false
	hide()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: cancel()

func offer(machine: Station, gears: int, delta: float):
	if active: return
	if machine == null:
		if visible: cancel()
		return
	kind = machine.kind
	layer = machine.progress
	stock = gears
	offered = kind != GEARS or stock > 0
	show()
	if holding and offered:
		held += delta
		if held >= 1.: begin(machine,gears)
	queue_redraw()

func begin(machine: Station, gears: int):
	if not active:
		prior_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	active = true
	holding = false
	pointer = -1
	held = 0.
	kind = machine.kind
	layer = machine.progress
	stock = gears
	match kind:
		DOTS,BLOBS: board.reset(kind == BLOBS,layer)
		LOCKS:
			needle = -PI*.5
			target = needle+randf_range(1.5,4.5)
			hits = 0
		GEARS:
			spin = 0
			turning = false
			direction = [-1,1].pick_random()
	queue_redraw()

func _process(delta):
	if active and kind == LOCKS:
		needle = wrapf(needle+delta*(2.2+layer*.41),-PI,PI)
		queue_redraw()

func tolerance() -> float:
	return .52-layer*.059

func strike():
	if absf(angle_difference(needle,target)) <= tolerance():
		hits += 1
		target = needle+randf_range(1.4,3.9)
		if hits >= 7: solved.emit()
	else:
		hits = 0
	queue_redraw()

func _input(e):
	if not visible or e.device == InputEvent.DEVICE_ID_EMULATION: return
	if e is InputEventKey:
		if e.echo: return
		var code = e.keycode if e.keycode != KEY_NONE else e.physical_keycode
		if not active and code == KEY_T and offered:
			holding = e.pressed
			if not holding: held = 0
		elif active and code == KEY_SPACE and kind == LOCKS:
			if e.pressed: strike()
		elif active and code == KEY_T:
			if e.pressed: cancel()
		else: return
		get_viewport().set_input_as_handled()
		return
	var touch := e is InputEventScreenTouch or e is InputEventScreenDrag
	var motion := e is InputEventScreenDrag or e is InputEventMouseMotion
	if not touch and not motion and not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
	var id: int = e.index if touch else -2
	var p: Vector2 = e.position-size*.5-Vector2(0,56)
	if motion:
		if pointer != id: return
		if active: drag(p)
	elif e.pressed:
		if pointer != -1: return
		if not active:
			if not offered or not HOLD_AREA.has_point(p): return
			holding = true
			pointer = id
		else:
			if not PANEL.has_point(p): return
			pointer = id
			if CLOSE.has_point(p):
				cancel()
			elif kind == LOCKS:
				strike()
			elif kind == GEARS:
				turning = p.length() > 30
				last_angle = p.angle()
			else:
				board.start(p)
	else:
		if pointer != id: return
		pointer = -1
		holding = false
		held = 0
		turning = false
		if active and kind in [DOTS,BLOBS]:
			drag(p)
			board.release()
	queue_redraw()
	get_viewport().set_input_as_handled()

func drag(p: Vector2):
	if kind == GEARS and turning and p.length() > 30:
		spin = maxf(0,spin+direction*angle_difference(last_angle,p.angle()))
		last_angle = p.angle()
		if spin >= TAU-.001: solved.emit()
	elif kind in [DOTS,BLOBS] and board.drag(p):
		solved.emit()

func title() -> String:
	match kind:
		DOTS: return Prefs.phrase("Dot Numberlink","Jalur titik","点つなぎ")
		BLOBS: return Prefs.phrase("Blob Numberlink","Jalur bebas","自由線")
		GEARS: return Prefs.phrase("Gears","Roda gigi","歯車")+"  × %d" % stock
		_: return Prefs.phrase("Locks","Kunci","ロック")

func line_label(y: float, text: String, points: int, color: Color):
	draw_string(ThemeDB.fallback_font,Vector2(-225,y),text,HORIZONTAL_ALIGNMENT_CENTER,450,points,color)

func _draw():
	draw_set_transform(size*.5+Vector2(0,56))
	if not active:
		draw_rect(HOLD_AREA,Color("0a1724f5"))
		draw_rect(Rect2(-178,212,356*held,5),MINT)
		line_label(175,title()+"    %d / 5" % layer,20,INK)
		var prompt := Prefs.phrase("Hold to repair","Tahan untuk memperbaiki","長押しで修理")
		if not DisplayServer.is_touchscreen_available(): prompt = "[ T ]   "+prompt
		if not offered: prompt = Prefs.phrase("Find a gear first","Cari roda gigi dulu","歯車を探そう")
		line_label(201,prompt,17,MINT if offered else GOLD)
		return
	draw_rect(PANEL,Color("0b1724fc"))
	draw_rect(PANEL,Color("39536a"),false,2.)
	for i in 5:
		draw_rect(Rect2(-237+i*95,-248,93,5),MINT if i < layer else (GOLD if i == layer else Color("314355")))
	line_label(-206,title(),24,INK)
	draw_line(Vector2(195,-224),Vector2(213,-206),MUTED,3,true)
	draw_line(Vector2(195,-206),Vector2(213,-224),MUTED,3,true)
	match kind:
		DOTS,BLOBS:
			var hint := Prefs.phrase("Link matching numbers","Hubungkan angka yang sama","同じ数字をつなごう")
			if kind == DOTS: hint += Prefs.phrase(" along the grid"," di kisi","（縦・横）")
			line_label(-168,hint,18,MINT)
			board.paint(self)
		LOCKS:
			line_label(-168,Prefs.phrase("Tap on white or press Space","Ketuk atau tekan Spasi di area putih","白い部分でタップかスペース"),18,MINT)
			draw_arc(Vector2.ZERO,120,0,TAU,100,Color("314356"),16,true)
			draw_arc(Vector2.ZERO,120,target-tolerance(),target+tolerance(),36,Color.WHITE,16,true)
			draw_line(Vector2.from_angle(needle)*55,Vector2.from_angle(needle)*139,GOLD,6,true)
			line_label(10,"%d / 7" % hits,30,INK)
		GEARS:
			line_label(-168,Prefs.phrase("Spin clockwise","Putar searah jarum jam","時計回りに回す") if direction > 0 else Prefs.phrase("Spin counterclockwise","Putar berlawanan jarum jam","反時計回りに回す"),18,MINT)
			for i in 12:
				var v := Vector2.from_angle(spin*direction+i*TAU/12)
				draw_line(v*79,v*112,GOLD,26,true)
			draw_arc(Vector2.ZERO,72,0,TAU,80,GOLD,43,true)
			draw_arc(Vector2.ZERO,136,-PI*.5,-PI*.5+direction*spin,96,MINT,7,true)
			line_label(8,"%d%%" % int(100*spin/TAU),21,INK)
	line_label(217,Prefs.phrase("Move to cancel","Bergerak untuk batal","移動で中止"),16,MUTED)
