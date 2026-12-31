extends Control

const Prefs := preload("res://systems/GameSettings.gd")

signal host_pressed(port: int)
signal join_pressed(address: String, port: int)
signal public_pressed(index: int)
signal leave_pressed
signal ready_pressed
signal survivor_pressed
signal killer_pressed
signal character_pressed
signal start_pressed

const Roster := preload("res://characters/Roster.gd")
const PublicRooms := preload("res://multiplayer/PublicRooms.gd")
enum Page { MODES, PRIVATE, PUBLIC, ROOM, WAIT }

var heading := Label.new()
var network_status := Label.new()
var transport := Label.new()
var roster_label := Label.new()
var address := LineEdit.new()
var public_endpoint := LineEdit.new()
var public_transport := OptionButton.new()
var configured_host := ""
var port := SpinBox.new()
var private_button := Button.new()
var public_button := Button.new()
var room_buttons: Array[Button] = []
var host_button := Button.new()
var join_button := Button.new()
var leave_button := Button.new()
var ready_button := Button.new()
var survivor_skin := Button.new()
var killer_skin := Button.new()
var survivor_button := Button.new()
var start_button := Button.new()
var killer_button := Button.new()
var character_button := Button.new()
var page := Page.MODES
var pending := false
var internet := false

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("09141dcc")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101e29f8")
	style.border_width_top = 4
	style.border_color = Color("ff936f")
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 20
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel",style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 800
	box.add_theme_constant_override("separation",10)
	panel.add_child(box)
	for label in [heading,transport,network_status,roster_label]:
		label.add_theme_font_size_override("font_size",20)
		label.modulate = Color("f4edda")
		box.add_child(label)
	heading.add_theme_font_size_override("font_size",36)
	transport.modulate = Color("9ebac9")
	transport.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	network_status.modulate = Color("a4e6bc")
	network_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	roster_label.add_theme_font_size_override("font_size",18)
	roster_label.add_theme_constant_override("line_spacing",5)
	address.placeholder_text = "Alamat IP host"
	address.custom_minimum_size.y = 52
	address.add_theme_font_size_override("font_size",23)
	box.add_child(address)
	public_transport.add_item("Internet")
	public_transport.add_item("Wi-Fi Lokal")
	public_transport.custom_minimum_size.y = 46
	box.add_child(public_transport)
	public_endpoint.placeholder_text = "Domain atau IP (host:port)"
	public_endpoint.max_length = 259
	public_endpoint.custom_minimum_size.y = 48
	public_endpoint.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	box.add_child(public_endpoint)
	public_transport.item_selected.connect(func(index: int):
		internet = index == 0
		show_public()
	)
	port.min_value = 1024
	port.max_value = 65535
	port.value = 7777
	port.prefix = "Port UDP "
	port.custom_minimum_size.y = 52
	port.get_line_edit().add_theme_font_size_override("font_size",23)
	box.add_child(port)
	private_button.text = "Private Server    /    IP dan port sendiri"
	public_button.text = "Public Server    /    Alpha, Beta, Ultra, Termos"
	add_button(box,private_button)
	add_button(box,public_button,true)
	for index in PublicRooms.NAMES.size():
		var button := Button.new()
		button.text = PublicRooms.NAMES[index]
		add_button(box,button,true)
		room_buttons.append(button)
		button.pressed.connect(public_pressed.emit.bind(index))
	for button in [host_button,join_button,killer_button,character_button,survivor_button,ready_button,start_button,leave_button]:
		if button in [character_button,survivor_button]:
			var row := HBoxContainer.new()
			box.add_child(row)
			add_button(row,button)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var skin := killer_skin if button == character_button else survivor_skin
			add_button(row,skin)
			skin.custom_minimum_size.x = 330
			continue
		add_button(box,button,button in [join_button,ready_button,start_button])
	host_button.text = "Buat Room"
	join_button.text = "Gabung Room"
	start_button.text = "Mulai Ronde"
	private_button.pressed.connect(func(): show_connection("Masukkan alamat IP host untuk bergabung."))
	public_button.pressed.connect(func(): show_public())
	host_button.pressed.connect(func(): host_pressed.emit(int(port.value)))
	join_button.pressed.connect(func(): join_pressed.emit(address.text,int(port.value)))
	leave_button.pressed.connect(go_back)
	survivor_button.pressed.connect(func(): survivor_pressed.emit())
	ready_button.pressed.connect(func(): ready_pressed.emit())
	killer_button.pressed.connect(func(): killer_pressed.emit())
	character_button.pressed.connect(func(): character_pressed.emit())
	start_button.pressed.connect(func(): start_pressed.emit())

func add_button(box: BoxContainer, button: Button, accent := false):
	box.add_child(button)
	button.custom_minimum_size.y = 52
	button.add_theme_font_size_override("font_size",22)
	for mode in ["normal","hover","pressed","disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("973926" if accent else "223b49")
		if mode=="disabled":
			style.bg_color = Color("192935")
		elif mode!="normal":
			style.bg_color = style.bg_color.lightened(.15)
		style.border_width_left = 4
		style.border_color = Color("ffab82" if accent else "6f9eaa")
		button.add_theme_stylebox_override(mode,style)

func go_back():
	if not pending and page in [Page.PRIVATE,Page.PUBLIC]:
		show_modes()
	else:
		leave_pressed.emit()

func switch_page(next: Page, title: String, message: String, waiting := false):
	page = next
	pending = waiting
	heading.text = title
	network_status.text = message
	transport.hide()
	roster_label.hide()
	private_button.visible = page == Page.MODES
	public_button.visible = page == Page.MODES
	for control in [address,port,host_button,join_button]:
		control.visible = page == Page.PRIVATE and not pending
	public_transport.visible = page == Page.PUBLIC and not pending
	public_endpoint.visible = public_transport.visible and internet and configured_host.is_empty()
	for button in room_buttons:
		button.visible = page == Page.PUBLIC and not pending
	for control in [killer_skin,survivor_skin,killer_button,character_button,ready_button,survivor_button,start_button]:
		control.hide()
	leave_button.text = Prefs.phrase("Cancel","Batal","キャンセル") if pending else Prefs.phrase("Back","Kembali","戻る")
	leave_button.visible = page != Page.WAIT

func show_modes():
	address.placeholder_text = Prefs.phrase("Host IP address","Alamat IP host","ホストのIPアドレス")
	public_endpoint.placeholder_text = Prefs.phrase("Domain or IP (host:port)","Domain atau IP (host:port)","ドメインまたはIP (host:port)")
	public_transport.set_item_text(1,Prefs.phrase("Local Wi-Fi","Wi-Fi Lokal","ローカルWi-Fi"))
	private_button.text = Prefs.phrase("Private Server / Custom IP and port","Private Server    /    IP dan port sendiri","プライベートサーバー / IPとポート指定")
	public_button.text = Prefs.phrase("Public Server / Alpha, Beta, Ultra, Termos","Public Server    /    Alpha, Beta, Ultra, Termos","公開サーバー / Alpha、Beta、Ultra、Termos")
	host_button.text = Prefs.phrase("Create Room","Buat Room","部屋を作る")
	join_button.text = Prefs.phrase("Join Room","Gabung Room","部屋に入る")
	start_button.text = Prefs.phrase("Start Round","Mulai Ronde","ラウンド開始")
	switch_page(Page.MODES,Prefs.phrase("Multiplayer","Multiplayer","マルチプレイ"),Prefs.phrase("Choose how to play together.","Pilih cara bermain bersama.","プレイ方法を選んでください。"))

func show_connection(message: String, waiting := false):
	switch_page(Page.PRIVATE,"Private Server",message,waiting)

func show_public(message := "", waiting := false):
	public_transport.select(0 if internet else 1)
	var hint := "Pilih server untuk bergabung lewat internet." if internet else "Gunakan Wi-Fi yang sama. Pemain pertama membuka server otomatis."
	switch_page(Page.PUBLIC,"Public Server",hint if message.is_empty() else message,waiting)
	transport.text = "2–9 pemain   •   Bot melengkapi 10 karakter   •   1 killer diundi"
	transport.show()

func show_room(is_host: bool, members: Dictionary, own_id: int, killer: int, character: int, endpoint: String, message: String, survivor: int, room: int, preference: int, choices: Dictionary):
	var public := room >= 0
	var capacity := PublicRooms.MAX_PLAYERS if public else 5
	var bots := (PublicRooms.TOTAL_ACTORS if public else 5)-members.size()
	var title: String = "Public   /   "+PublicRooms.NAMES[room] if public else "Private Server"
	switch_page(Page.ROOM,title,message)
	transport.text = "%d/%d pemain   •   %d bot   •   %s" % [members.size(),capacity,bots,endpoint]
	transport.show()
	var ids := members.keys()
	ids.sort()
	var rows := PackedStringArray()
	for id in ids:
		var mode := "Killer" if id==killer else "Survivor"
		if public:
			mode = PublicRooms.PREFERENCES[choices.get(id,0)]
		var state := "Siap" if members[id] else "Belum siap"
		rows.append("%s   ·   %s   ·   %s" % [player_name(id,own_id),mode,state])
	# Two columns keep the controls reachable with nine entries on landscape phones.
	if public:
		roster_label.text = ""
		for n in range(0,rows.size(),2):
			roster_label.text += ("\n" if n else "")+rows[n]
			if n+1 < rows.size():
				roster_label.text += "\t"+rows[n+1]
		roster_label.tab_stops = PackedFloat32Array([405.0])
	else:
		roster_label.text = "\n".join(rows)
	roster_label.show()
	if message.is_empty():
		if public:
			network_status.text = "Killer diundi dari peminat. Ronde mulai saat semua siap."
		else:
			network_status.text = "Host memilih killer dan memulai ronde setelah semua siap."
	killer_button.visible = is_host or public
	character_button.visible = is_host or public
	ready_button.visible = not is_host or public
	survivor_button.visible = own_id!=killer or public
	survivor_skin.visible = survivor_button.visible
	killer_skin.visible = public or own_id == killer
	survivor_button.text = "Survivor  /  "+Roster.PROFILES[survivor].resource_name+"    ›"
	start_button.visible = is_host and not public
	start_button.disabled = members.size()<2 or not members.values().all(func(value): return value)
	if public:
		killer_button.text = "Pilihan peran  /  "+PublicRooms.PREFERENCES[preference]+"    ›"
	else:
		killer_button.text = "Killer  /  "+player_name(killer,own_id)+"    ›"
	character_button.text = "Karakter killer  /  "+Roster.PROFILES[character].resource_name+"    ›"
	ready_button.text = Prefs.phrase("Unready","Batalkan Siap","準備を解除") if members.get(own_id,false) else Prefs.phrase("Ready","Siap","準備完了")
	ready_button.disabled = not members.has(own_id)
	leave_button.text = Prefs.phrase("Leave Room","Keluar Room","部屋を出る")

func show_wait(seconds: int):
	switch_page(Page.WAIT,"Ronde berlangsung","Kamu tereliminasi")
	transport.text = "Ronde berakhir dalam %02d:%02d" % [floori(seconds/60.0),seconds%60]
	transport.show()

func player_name(id: int, own_id: int) -> String:
	var caption := "Host" if id==1 else "Pemain %04d" % (id%10000)
	return caption+" (kamu)" if id==own_id else caption
