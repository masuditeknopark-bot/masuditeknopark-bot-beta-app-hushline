extends Node3D

signal online_closed
signal arena_visible(enabled: bool)

const Round := preload("res://systems/SurvivalRound.gd")
const Match := preload("res://multiplayer/NetworkMatch.gd")
const Menu := preload("res://multiplayer/RoomMenu.gd")
const DEFAULT_PORT := 7777
const SERVER := 1
const MAX_GUESTS := 4
const SNAPSHOT_RATE := .05

var panel := Menu.new()
var room_layer := CanvasLayer.new()
var peer: ENetMultiplayerPeer
var host := false
var connecting := false
var members: Dictionary = {}
var survivor_choices: Dictionary = {}
var local_survivor := 0
var killer_id := SERVER
var killer_profile := 1
var stage: Node3D
var epoch := 0
var snapshot_left := 0.0
var shown_seconds := 0
var address_text := ""
var in_room := false
var local_eliminated := false

func _ready():
	var scene_network := multiplayer as SceneMultiplayer
	if scene_network:
		scene_network.server_relay = false
	add_child(room_layer)
	room_layer.add_child(panel)
	room_layer.hide()
	panel.host_pressed.connect(start_host)
	panel.join_pressed.connect(join_host)
	panel.leave_pressed.connect(leave)
	panel.ready_pressed.connect(toggle_ready)
	panel.killer_pressed.connect(next_killer)
	panel.character_pressed.connect(next_character)
	panel.survivor_pressed.connect(next_survivor)
	panel.start_pressed.connect(start_match)
	multiplayer.peer_connected.connect(on_peer_join)
	multiplayer.peer_disconnected.connect(on_peer_leave)
	multiplayer.connected_to_server.connect(on_client_connected)
	multiplayer.connection_failed.connect(on_connection_failed)
	multiplayer.server_disconnected.connect(on_server_disconnected)

func open(default_character: int):
	killer_profile = default_character if default_character in [1,2] else 1
	local_survivor = 3 if default_character==3 else 0
	room_layer.show()
	panel.show_connection("Masukkan alamat IP host untuk bergabung.")

func start_host(port: int):
	if peer != null:
		return
	var connection := ENetMultiplayerPeer.new()
	var error := connection.create_server(port,MAX_GUESTS)
	if error != OK:
		panel.show_connection("Host gagal membuka port %d. %s" % [port,error_string(error)])
		return
	peer = connection
	host = true
	in_room = true
	members = {SERVER:true}
	survivor_choices = {SERVER:local_survivor}
	killer_id = SERVER
	address_text = host_address(port)
	multiplayer.multiplayer_peer = peer
	update_room()

func host_address(port: int) -> String:
	var addresses := PackedStringArray()
	for address in IP.get_local_addresses():
		var local_ipv4 := address.begins_with("192.168.") or address.begins_with("10.")
		if address.begins_with("172."):
			var subnet := int(address.get_slice(".",1))
			local_ipv4 = subnet >= 16 and subnet <= 31
		if local_ipv4:
			addresses.append(address)
	if addresses.is_empty():
		return "Port UDP %d" % port
	return "%s  ·  UDP %d" % [" / ".join(addresses.slice(0,2)),port]

func join_host(address: String, port: int):
	if peer != null:
		return
	address = address.strip_edges()
	if address.is_empty() or address.length()>253:
		panel.show_connection("Masukkan alamat IP atau nama host yang valid.")
		return
	var connection := ENetMultiplayerPeer.new()
	var error := connection.create_client(address,port)
	if error != OK:
		panel.show_connection("Tidak bisa bergabung. "+error_string(error))
		return
	peer = connection
	connecting = true
	address_text = "%s / UDP %d" % [address,port]
	multiplayer.multiplayer_peer = peer
	panel.show_connection("Menghubungkan ke "+address_text,true)

func on_client_connected():
	connecting = false
	in_room = true
	update_room()

func on_connection_failed():
	if not host and peer != null:
		reset_connection()
		panel.show_connection("Gagal terhubung. Periksa alamat dan port UDP host.")

func on_server_disconnected():
	if not host and peer != null:
		reset_connection()
		room_layer.show()
		panel.show_connection("Koneksi ke host terputus.")

func on_peer_join(id: int):
	if not host:
		return
	if is_instance_valid(stage):
		peer.disconnect_peer.call_deferred(id)
		return
	members[id] = false
	broadcast_room()

func on_peer_leave(id: int):
	if not host or not members.has(id):
		return
	members.erase(id)
	survivor_choices.erase(id)
	if is_instance_valid(stage):
		stage.remove_peer(id)
	else:
		if killer_id == id:
			killer_id = SERVER
		broadcast_room()

func leave():
	if is_instance_valid(stage):
		return
	reset_connection()
	room_layer.hide()
	online_closed.emit()

func reset_connection():
	host = false
	connecting = false
	in_room = false
	local_eliminated = false
	discard_stage()
	if peer != null:
		var previous := peer
		peer = null
		multiplayer.multiplayer_peer = null
		previous.close()
	members.clear()
	survivor_choices.clear()
	killer_id = SERVER

func discard_stage():
	if is_instance_valid(stage):
		stage.conceal_view()
		remove_child(stage)
		stage.queue_free()
		stage = null
	arena_visible.emit(false)

func toggle_ready():
	if not in_room or host or is_instance_valid(stage):
		return
	ask_ready.rpc_id(SERVER,not members.get(multiplayer.get_unique_id(),false))

func next_killer():
	if not host or is_instance_valid(stage):
		return
	var ids := members.keys()
	ids.sort()
	killer_id = ids[(ids.find(killer_id)+1)%ids.size()]
	broadcast_room()

func next_survivor():
	if not in_room or is_instance_valid(stage):
		return
	local_survivor = 3 if local_survivor==0 else 0
	if host:
		survivor_choices[SERVER] = local_survivor
	else:
		choose_survivor.rpc_id(SERVER,local_survivor)
	update_room()

@rpc("any_peer","call_remote","reliable")
func choose_survivor(index: int):
	var sender := multiplayer.get_remote_sender_id()
	if host and not is_instance_valid(stage) and members.has(sender) and index in [0,3]:
		survivor_choices[sender] = index

func next_character():
	if not host or is_instance_valid(stage):
		return
	killer_profile = 2 if killer_profile==1 else 1
	broadcast_room()

func broadcast_room(message := ""):
	update_room(message)
	for id in members:
		if guest_connected(id):
			receive_room.rpc_id(id,members,killer_id,killer_profile,message)

func guest_connected(id: int) -> bool:
	if id == SERVER or peer == null:
		return false
	var connection := peer.get_peer(id)
	return connection != null and connection.get_state() == ENetPacketPeer.STATE_CONNECTED

func update_room(message := ""):
	panel.show_room(host,members,multiplayer.get_unique_id(),killer_id,killer_profile,address_text,message,local_survivor)

func start_match():
	if not host or is_instance_valid(stage) or members.size() < 2 or not members.values().all(func(ready): return ready):
		return
	var roles: Dictionary = {}
	for id in members:
		roles[id] = killer_profile if id==killer_id else survivor_choices.get(id,0)
	epoch += 1
	open_match(roles,killer_id)
	for id in members:
		if guest_connected(id):
			begin_round.rpc_id(id,epoch,roles,killer_id)

func open_match(roles: Dictionary, selected_killer: int):
	local_eliminated = false
	shown_seconds = int(Round.ROUND_SECONDS)
	var match_stage := Match.new()
	match_stage.authoritative = host
	match_stage.local_peer = multiplayer.get_unique_id()
	match_stage.roles = roles
	match_stage.killer_peer = selected_killer
	stage = match_stage
	add_child(match_stage)
	if host:
		stage.resolved.connect(on_round_resolved)
		stage.eliminated.connect(on_eliminated)
		stage.glitch_for.connect(on_glitch)
	room_layer.hide()
	arena_visible.emit(true)

func on_eliminated(id: int):
	if id < 0:
		return
	if id == SERVER:
		local_elimination()
	elif members.has(id) and guest_connected(id):
		notify_elimination.rpc_id(id,epoch)

func local_elimination():
	local_eliminated = true
	stage.conceal_view()
	arena_visible.emit(false)
	room_layer.show()
	panel.show_wait(shown_seconds)

func on_glitch(id: int, duration: float, coverage: float):
	if members.has(id) and guest_connected(id):
		notify_glitch.rpc_id(id,epoch,duration,coverage)

func on_round_resolved(killer_won: bool):
	end_host_round.call_deferred(killer_won)

func end_host_round(killer_won: bool):
	if not host or not is_instance_valid(stage):
		return
	var message := "Killer menang." if killer_won else "Survivor menang."
	for id in members:
		if guest_connected(id):
			finish_round.rpc_id(id,epoch,message)
	discard_stage()
	if not members.has(killer_id):
		killer_id = SERVER
	for id in members:
		members[id] = id==SERVER
	broadcast_room(message)
	room_layer.show()

func _physics_process(delta: float):
	if not is_instance_valid(stage):
		return
	if host:
		snapshot_left -= delta
		if snapshot_left <= 0.0 and not stage.round_state.ended:
			snapshot_left = SNAPSHOT_RATE
			shown_seconds = ceili(stage.round_state.time_left)
			if local_eliminated:
				panel.show_wait(shown_seconds)
			var effect_rows: Array = stage.world_effects()
			for id in members:
				if stage.fighters.has(id) and guest_connected(id):
					world_state.rpc_id(id,epoch,stage.snapshot_for(id),effect_rows)
	elif not local_eliminated:
		send_inputs()

func send_inputs():
	var touch = stage.hud
	var yaw: float = stage.pivot.rotation.y
	send_motion.rpc_id(SERVER,epoch,touch.movement(),touch.fast or Input.is_key_pressed(KEY_SHIFT),
		touch.low or Input.is_key_pressed(KEY_CTRL),yaw,touch.shiftlock)
	for slot in touch.take_killer_requests():
		send_ability.rpc_id(SERVER,epoch,slot,yaw)
	if touch.cast:
		send_ability.rpc_id(SERVER,epoch,0,yaw)
		touch.cast = false
	if touch.ghostcast:
		send_ability.rpc_id(SERVER,epoch,1,yaw)
		touch.ghostcast = false
	if touch.colacast:
		send_ability.rpc_id(SERVER,epoch,2,yaw)
		touch.colacast = false

@rpc("any_peer","call_remote","reliable")
func ask_ready(value: bool):
	if not host or is_instance_valid(stage):
		return
	var sender := multiplayer.get_remote_sender_id()
	if members.has(sender):
		members[sender] = value
		broadcast_room()

@rpc("authority","call_remote","reliable")
func receive_room(roster: Dictionary, selected_killer: int, character: int, message: String):
	var had_roster := members.has(multiplayer.get_unique_id())
	members = roster
	if not had_roster and local_survivor==3 and members.has(multiplayer.get_unique_id()):
		choose_survivor.rpc_id(SERVER,local_survivor)
	killer_id = selected_killer
	killer_profile = character
	update_room(message)

@rpc("authority","call_remote","reliable")
func begin_round(id: int, roles: Dictionary, selected_killer: int):
	if is_instance_valid(stage) or not roles.has(multiplayer.get_unique_id()):
		return
	epoch = id
	open_match(roles,selected_killer)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func send_motion(id: int, axis: Vector2, fast: bool, low: bool, yaw: float, shiftlock: bool):
	var sender := multiplayer.get_remote_sender_id()
	if host and id==epoch and is_instance_valid(stage) and members.has(sender):
		stage.set_motion(sender,axis,fast,low,yaw,shiftlock)

@rpc("any_peer","call_remote","reliable",2)
func send_ability(id: int, slot: int, yaw: float):
	var sender := multiplayer.get_remote_sender_id()
	if host and id==epoch and is_instance_valid(stage) and members.has(sender):
		stage.queue_ability(sender,slot,yaw)

@rpc("authority","call_remote","unreliable_ordered",1)
func world_state(id: int, state: Array, effect_rows: Array):
	if id != epoch or not is_instance_valid(stage):
		return
	shown_seconds = state[1]
	if local_eliminated:
		panel.show_wait(shown_seconds)
	else:
		stage.apply_snapshot(state,effect_rows)

@rpc("authority","call_remote","reliable")
func notify_elimination(id: int):
	if id==epoch and is_instance_valid(stage):
		local_elimination()

@rpc("authority","call_remote","reliable",2)
func notify_glitch(id: int, duration: float, coverage: float):
	if id==epoch and is_instance_valid(stage) and not local_eliminated:
		stage.hud.play_glitch(duration,coverage)

@rpc("authority","call_remote","reliable")
func finish_round(id: int, message: String):
	if id!=epoch or not is_instance_valid(stage):
		return
	discard_stage()
	update_room(message)
	room_layer.show()
