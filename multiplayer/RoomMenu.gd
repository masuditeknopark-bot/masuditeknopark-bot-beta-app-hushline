extends Control

signal host_pressed(port: int)
signal join_pressed(address: String, port: int)
signal leave_pressed
signal ready_pressed
signal survivor_pressed
signal killer_pressed
signal character_pressed
signal start_pressed

const Roster := preload("res://characters/Roster.gd")
var network_status := Label.new()
var transport := Label.new()
var roster_label := Label.new()
var address := LineEdit.new()
var port := SpinBox.new()
var host_button := Button.new()
var join_button := Button.new()
var leave_button := Button.new()
var ready_button := Button.new()
var survivor_button := Button.new()
var start_button := Button.new()
var killer_button := Button.new()
var character_button := Button.new()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("121d2adb")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 530
	box.add_theme_constant_override("separation",10)
	center.add_child(box)
	var heading := Label.new()
	heading.text = "Multiplayer"
	heading.add_theme_font_size_override("font_size",39)
	box.add_child(heading)
	for label in [transport,network_status,roster_label]:
		label.add_theme_font_size_override("font_size",20)
		box.add_child(label)
	network_status.modulate = Color("a4e6bc")
	address.placeholder_text = "Alamat IP host"
	address.custom_minimum_size.y = 51
	address.add_theme_font_size_override("font_size",23)
	box.add_child(address)
	port.min_value = 1024
	port.max_value = 65535
	port.value = 7777
	port.prefix = "Port UDP "
	port.custom_minimum_size.y = 50
	port.get_line_edit().add_theme_font_size_override("font_size",23)
	box.add_child(port)
	for button in [host_button,join_button,killer_button,character_button,survivor_button,ready_button,start_button,leave_button]:
		button.custom_minimum_size.y = 54
		button.add_theme_font_size_override("font_size",23)
		box.add_child(button)
	host_button.text = "Buat Room"
	join_button.text = "Gabung Room"
	start_button.text = "Mulai Ronde"
	host_button.pressed.connect(func(): host_pressed.emit(int(port.value)))
	join_button.pressed.connect(func(): join_pressed.emit(address.text,int(port.value)))
	leave_button.pressed.connect(func(): leave_pressed.emit())
	survivor_button.pressed.connect(func(): survivor_pressed.emit())
	ready_button.pressed.connect(func(): ready_pressed.emit())
	killer_button.pressed.connect(func(): killer_pressed.emit())
	character_button.pressed.connect(func(): character_pressed.emit())
	start_button.pressed.connect(func(): start_pressed.emit())

func show_connection(message: String, pending := false):
	network_status.text = message
	transport.hide()
	roster_label.hide()
	address.show()
	port.show()
	host_button.show()
	join_button.show()
	host_button.disabled = pending
	join_button.disabled = pending
	killer_button.hide()
	character_button.hide()
	ready_button.hide()
	survivor_button.hide()
	start_button.hide()
	leave_button.text = "Batal" if pending else "Kembali"
	leave_button.show()

func show_room(is_host: bool, members: Dictionary, own_id: int, killer: int, character: int, endpoint: String, message: String, survivor: int):
	transport.text = endpoint
	transport.show()
	var ids := members.keys()
	ids.sort()
	var rows := PackedStringArray()
	for id in ids:
		var mode := "Killer" if id==killer else "Survivor"
		var state := "Siap" if members[id] else "Belum siap"
		rows.append("%s   ·   %s   ·   %s" % [player_name(id,own_id),mode,state])
	roster_label.text = "\n".join(rows)
	roster_label.show()
	network_status.text = message if not message.is_empty() else "%d/5 pemain  ·  %d bot pengisi" % [members.size(),5-members.size()]
	address.hide()
	port.hide()
	host_button.hide()
	join_button.hide()
	killer_button.visible = is_host
	character_button.visible = is_host
	ready_button.visible = not is_host
	survivor_button.visible = own_id!=killer
	survivor_button.text = "Survivor  /  "+Roster.PROFILES[survivor].resource_name
	start_button.visible = is_host
	start_button.disabled = members.size()<2 or not members.values().all(func(value): return value)
	killer_button.text = "Killer  /  "+player_name(killer,own_id)
	character_button.text = "Karakter  /  "+Roster.PROFILES[character].resource_name
	ready_button.text = "Batalkan Siap" if members.get(own_id,false) else "Siap"
	leave_button.text = "Keluar Room"
	leave_button.show()

func show_wait(seconds: int):
	network_status.text = "Kamu tereliminasi"
	transport.text = "Ronde berakhir dalam %02d:%02d" % [floori(seconds/60.0),seconds%60]
	transport.show()
	roster_label.hide()
	for control in [address,port,host_button,join_button,killer_button,character_button,survivor_button,ready_button,start_button,leave_button]:
		control.hide()

func player_name(id: int, own_id: int) -> String:
	var caption := "Host" if id==1 else "Pemain %04d" % (id%10000)
	return caption+" (kamu)" if id==own_id else caption
