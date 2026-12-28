extends AcceptDialog

signal changed

const Prefs := preload("res://systems/GameSettings.gd")
var tabs := TabContainer.new()
var labels: Array = []
var pages: Array[VBoxContainer] = []
var choices: Array = []
var graphics_fields: Array[Control] = []
var potato_summary := Label.new()
const OPTION_TEXT := {
	"Auto":["Auto","Otomatis","自動"],"OFF":["Off","Mati","オフ"],"ON":["On","Aktif","オン"],
	"L joystick":["Joystick left","Joystick kiri","左スティック"],
	"R joystick":["Joystick right","Joystick kanan","右スティック"],
	"Infinite":["Infinite","Tak terbatas","無制限"],
}
var page_names := [
	["General","Umum","一般"],["Audio","Audio","オーディオ"],
	["Graphics","Grafis","グラフィック"],["Customize","Kontrol","カスタマイズ"],
	["Language","Bahasa","言語"],["Devs","Devs","Devs"]
]

func _ready():
	add_child(tabs)
	tabs.custom_minimum_size = Vector2(640,325)
	for names in page_names:
		var pad := MarginContainer.new()
		tabs.add_child(pad)
		for edge in ["top","bottom","left","right"]:
			pad.add_theme_constant_override("margin_"+edge,18)
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		pad.add_child(scroll)
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation",12)
		scroll.add_child(page)
		pages.append(page)
	slider(0,["Camera sensitivity","Sensitivitas kamera","カメラ感度"],"sensitivity",.5,2.0,.1)
	choice(0,["Default shift lock","Shift lock otomatis","シフトロックの初期設定"],"shiftlock",["OFF","ON"],[false,true])
	slider(1,["Main audio","Audio utama","マスター音量"],"main_audio",0,100,1)
	slider(1,["Chase audio","Audio pengejaran","チェイス音量"],"chase_audio",0,100,1)
	slider(1,["LMS audio","Audio LMS","LMS 音量"],"lms_audio",0,100,1)
	choice(2,["Potato Mode","Mode Kentang","軽量モード"],"potato",["OFF","ON"],[false,true])
	pages[2].add_child(potato_summary)
	choice(2,["Render distance","Jarak render","描画距離"],"render_distance",["Auto","60 m","100 m","140 m","Infinite"],[0,60,100,140,-1])
	slider(2,["3D resolution","Resolusi 3D","3D 解像度"],"resolution_percent",10,100,1)
	choice(2,["High render","Render tinggi","高解像度描画"],"high_render",["Auto","OFF","ON"],[-1,0,1])
	choice(2,["Graphics workload","Beban grafis","描画負荷"],"processing",["Auto","GPU","CPU Lite"],[0,1,2])
	choice(2,["Higher shadows","Bayangan tinggi","高品質シャドウ"],"higher_shadows",["Auto","OFF","ON"],[-1,0,1])
	choice(2,["Performance Monitor","Monitor Performa","パフォーマンス表示"],"fps_show",["OFF","ON"],[false,true])
	choice(2,["FPS limit","Batas FPS","FPS 上限"],"fps_limit",["Auto","30","45","60","90","120","∞"],[0,30,45,60,90,120,-1])
	choice(3,["Touch layout","Layout sentuh","タッチ配置"],"layout",["L joystick","R joystick"],[0,1])
	choice(3,["Button size","Ukuran tombol","ボタンサイズ"],"button_size",["80%","100%","110%"],[.8,1.0,1.1])
	choice(4,["Display language","Bahasa tampilan","表示言語"],"language",["English","Indonesia","日本語"],[0,1,2])
	choice(5,["Show Hitbox","Tampilkan hitbox","ヒットボックス表示"],"show_hitbox",["OFF","ON"],[false,true])
	choice(5,["Show Collision Hitbox","Tampilkan batas tabrakan","衝突判定表示"],"show_collision",["OFF","ON"],[false,true])
	choice(5,["Show Ping","Tampilkan ping","Ping 表示"],"show_ping",["OFF","ON"],[false,true])
	choice(5,["Show Game Version in Game","Tampilkan versi saat bermain","ゲーム中のバージョン表示"],"show_version",["OFF","ON"],[false,true])
	refresh_text()

func row(page: int, words: Array) -> HBoxContainer:
	var line := HBoxContainer.new()
	pages[page].add_child(line)
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	labels.append([label,words])
	return line

func choice(page: int, words: Array, key: String, options: Array, values: Array):
	var field := OptionButton.new()
	row(page,words).add_child(field)
	field.custom_minimum_size.x = 220
	for text in options:
		field.add_item(text)
	choices.append([field,options])
	field.select(maxi(0,values.find(Prefs.value(key))))
	field.item_selected.connect(func(index): save_option(key,values[index]))
	if page==2 and key!="potato":
		graphics_fields.append(field)

func slider(page: int, words: Array, key: String, lo: float, hi: float, interval: float):
	var line := row(page,words)
	var field := HSlider.new()
	field.custom_minimum_size = Vector2(165,28)
	field.min_value = lo
	field.max_value = hi
	field.step = interval
	var saved := float(Prefs.value(key))
	var automatic := key=="resolution_percent" and saved==0.0
	field.value = 100.0 if automatic else saved
	line.add_child(field)
	var amount := Label.new()
	amount.custom_minimum_size.x = 48
	amount.text = Prefs.phrase("Auto","Otomatis","自動") if automatic else slider_caption(key,field.value)
	line.add_child(amount)
	field.value_changed.connect(func(number):
		amount.text = slider_caption(key,number)
		save_option(key,number))
	if page==2:
		graphics_fields.append(field)

func slider_caption(key: String, number: float) -> String:
	return "%d%%" % int(number) if key=="resolution_percent" else str(number)

func save_option(key: String, setting: Variant):
	Prefs.update(key,setting)
	refresh_text()
	changed.emit()

func refresh_text():
	title = Prefs.phrase("Settings","Pengaturan","設定")
	ok_button_text = Prefs.phrase("Close","Tutup","閉じる")
	var potato := bool(Prefs.value("potato"))
	potato_summary.visible = potato
	potato_summary.text = Prefs.phrase("10% · 60 m · 30 FPS · Shadows off","10% · 60 m · 30 FPS · Bayangan mati","10% · 60 m · 30 FPS · シャドウなし")
	for field in graphics_fields:
		if field is OptionButton:
			field.disabled = potato
		elif field is Slider:
			field.editable = not potato
	for i in page_names.size():
		var words: Array = page_names[i]
		tabs.set_tab_title(i,Prefs.phrase(words[0],words[1],words[2]))
	for entry in labels:
		var words: Array = entry[1]
		entry[0].text = Prefs.phrase(words[0],words[1],words[2])
	for entry in choices:
		var options: Array = entry[1]
		for i in options.size():
			if OPTION_TEXT.has(options[i]):
				var words: Array = OPTION_TEXT[options[i]]
				entry[0].set_item_text(i,Prefs.phrase(words[0],words[1],words[2]))
