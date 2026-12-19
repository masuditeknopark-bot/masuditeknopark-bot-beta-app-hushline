extends AcceptDialog

signal changed

const Prefs := preload("res://systems/GameSettings.gd")
var tabs := TabContainer.new()
var labels: Array = []
var pages: Array[VBoxContainer] = []
var choices: Array = []
const OPTION_TEXT := {
	"Auto":["Auto","Otomatis","自動"],"OFF":["Off","Mati","オフ"],"ON":["On","Aktif","オン"],
	"L joystick":["Joystick left","Joystick kiri","左スティック"],
	"R joystick":["Joystick right","Joystick kanan","右スティック"],
}
var page_names := [
	["General","Umum","一般"],["Audio","Audio","オーディオ"],
	["Graphics","Grafis","グラフィック"],["Customize","Kontrol","カスタマイズ"],
	["Language","Bahasa","言語"]
]

func _ready():
	add_child(tabs)
	tabs.custom_minimum_size = Vector2(640,325)
	for names in page_names:
		var pad := MarginContainer.new()
		tabs.add_child(pad)
		for edge in ["top","bottom","left","right"]:
			pad.add_theme_constant_override("margin_"+edge,18)
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation",12)
		pad.add_child(page)
		pages.append(page)
	slider(0,["Camera sensitivity","Sensitivitas kamera","カメラ感度"],"sensitivity",.5,2.0,.1)
	choice(0,["Default shift lock","Shift lock otomatis","シフトロックの初期設定"],"shiftlock",["OFF","ON"],[false,true])
	slider(1,["Main audio","Audio utama","マスター音量"],"main_audio",0,100,1)
	slider(1,["Chase audio","Audio pengejaran","チェイス音量"],"chase_audio",0,100,1)
	slider(1,["LMS audio","Audio LMS","LMS 音量"],"lms_audio",0,100,1)
	choice(2,["High render","Render tinggi","高解像度描画"],"high_render",["Auto","OFF","ON"],[-1,0,1])
	choice(2,["Graphics workload","Beban grafis","描画負荷"],"processing",["Auto","GPU","CPU Lite"],[0,1,2])
	choice(2,["Higher shadows","Bayangan tinggi","高品質シャドウ"],"higher_shadows",["Auto","OFF","ON"],[-1,0,1])
	choice(2,["Show FPS","Tampilkan FPS","FPS を表示"],"fps_show",["OFF","ON"],[false,true])
	choice(2,["FPS limit","Batas FPS","FPS 上限"],"fps_limit",["Auto","30","45","60","90","120","∞"],[0,30,45,60,90,120,-1])
	choice(3,["Touch layout","Layout sentuh","タッチ配置"],"layout",["L joystick","R joystick"],[0,1])
	choice(3,["Button size","Ukuran tombol","ボタンサイズ"],"button_size",["80%","100%","110%"],[.8,1.0,1.1])
	choice(4,["Display language","Bahasa tampilan","表示言語"],"language",["English","Indonesia","日本語"],[0,1,2])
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

func slider(page: int, words: Array, key: String, lo: float, hi: float, interval: float):
	var line := row(page,words)
	var field := HSlider.new()
	field.custom_minimum_size = Vector2(165,28)
	field.min_value = lo
	field.max_value = hi
	field.step = interval
	field.value = float(Prefs.value(key))
	line.add_child(field)
	var amount := Label.new()
	amount.custom_minimum_size.x = 48
	amount.text = str(field.value)
	line.add_child(amount)
	field.value_changed.connect(func(number):
		amount.text = str(number)
		save_option(key,number))

func save_option(key: String, setting: Variant):
	Prefs.update(key,setting)
	refresh_text()
	changed.emit()

func refresh_text():
	title = Prefs.phrase("Settings","Pengaturan","設定")
	ok_button_text = Prefs.phrase("Close","Tutup","閉じる")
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
