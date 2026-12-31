extends Node3D

signal online_closed
signal arena_visible(enabled: bool)

const Round := preload("res://systems/SurvivalRound.gd")
const Match := preload("res://multiplayer/NetworkMatch.gd")
const Menu := preload("res://multiplayer/RoomMenu.gd")
const PublicRooms := preload("res://multiplayer/PublicRooms.gd")
const Discovery := preload("res://multiplayer/LanDiscovery.gd")
const Roster := preload("res://characters/Roster.gd")
const Wallet := preload("res://systems/PlayerPoints.gd")
const CONNECT_TIMEOUT_MS := 9000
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
var killer_choices: Dictionary = {}
var guest_unlocks: Dictionary = {}
var preferences: Dictionary = {}
var local_preference := PublicRooms.Preference.RANDOM
var local_survivor := 0
var public_index := -1
var public_address := PublicRooms.public_host()
var internet_attempt := false
var dns_id := IP.RESOLVER_INVALID_ID
var target_port := 0
var awaiting_roster := false
var attempted_host := ""
var dedicated := false
var discovery: Discovery
var connection_deadline := 0
var countdown := 0.0
var killer_id := SERVER
var killer_profile := 1
var stage: Node3D
var arena_index := 0
var local_skin := 0
var local_skins := {}
var skins := {}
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
	panel.public_pressed.connect(select_public)
	panel.host_pressed.connect(start_host)
	panel.join_pressed.connect(join_host)
	panel.leave_pressed.connect(leave)
	panel.ready_pressed.connect(toggle_ready)
	panel.killer_pressed.connect(next_killer)
	panel.character_pressed.connect(next_character)
	panel.survivor_pressed.connect(next_survivor)
	panel.survivor_skin.pressed.connect(next_skin.bind(false))
	panel.killer_skin.pressed.connect(next_skin.bind(true))
	panel.start_pressed.connect(start_match)
	multiplayer.peer_connected.connect(on_peer_join)
	multiplayer.peer_disconnected.connect(on_peer_leave)
	multiplayer.connected_to_server.connect(on_client_connected)
	multiplayer.connection_failed.connect(on_connection_failed)
	multiplayer.server_disconnected.connect(on_server_disconnected)
	var requested := PublicRooms.argument("public-server")
	if not requested.is_empty() and DisplayServer.get_name()=="headless":
		dedicated = true
		public_index = PublicRooms.NAMES.find(requested.capitalize())
		if public_index < 0:
			push_error("Use --public-server=alpha, beta, ultra or termos")
			get_tree().quit(1)
			return
		start_host(PublicRooms.BASE_PORT+public_index)

func open(default_character: int):
	Wallet.load_wallet()
	local_skins = {default_character:local_skin}
	killer_profile = default_character if default_character in Roster.KILLERS and Wallet.owns(default_character) else 1
	local_survivor = default_character if default_character in Roster.SURVIVORS and Wallet.owns(default_character) else 0
	local_preference = PublicRooms.Preference.RANDOM
	room_layer.show()
	panel.internet = true
	panel.configured_host = public_address
	panel.public_endpoint.text = PublicRooms.saved_host()
	panel.show_modes()

func select_public(index: int):
	if connecting or peer != null or discovery != null or index < 0 or index >= PublicRooms.NAMES.size():
		return
	public_index = index
	internet_attempt = panel.internet
	if internet_attempt:
		var endpoint := public_address if not public_address.is_empty() else panel.public_endpoint.text.strip_edges()
		var address := endpoint
		var port := PublicRooms.BASE_PORT + index
		if endpoint.count(":") == 1:
			address = endpoint.get_slice(":", 0)
			var digits := endpoint.get_slice(":", 1)
			if digits.length() > 5 or not digits.is_valid_int() or digits.begins_with("+") or digits.to_int() < 1 or digits.to_int() > 65535:
				connection_problem("Port UDP harus 1–65535.")
				return
			port = digits.to_int()
		if not PublicRooms.valid_host(address):
			connection_problem("Masukkan domain atau IP, misalnya server.example:12345.")
			return
		attempted_host = endpoint
		target_port = port
		if address.is_valid_ip_address():
			join_host(address,port)
		else:
			dns_id = IP.resolve_hostname_queue_item(address, IP.TYPE_ANY)
			if dns_id == IP.RESOLVER_INVALID_ID:
				connection_problem("DNS: " + address)
				return
			connecting = true
			connection_deadline = Time.get_ticks_msec() + CONNECT_TIMEOUT_MS
			panel.show_public("DNS: " + address, true)
		return
	panel.show_public("Mencari %s di jaringan ini…" % PublicRooms.NAMES[index],true)
	discovery = Discovery.new()
	if not discovery.search(index):
		connection_problem("Pencarian server gagal. Periksa koneksi Wi-Fi.")

func _exit_tree():
	clear_lookup()

func clear_lookup():
	if dns_id != IP.RESOLVER_INVALID_ID:
		IP.erase_resolve_item(dns_id)
		dns_id = IP.RESOLVER_INVALID_ID

func poll_lookup():
	var status := IP.get_resolve_item_status(dns_id)
	if status == IP.RESOLVER_STATUS_WAITING and Time.get_ticks_msec() < connection_deadline:
		return
	var address := ""
	if status == IP.RESOLVER_STATUS_DONE:
		for candidate in IP.get_resolve_item_addresses(dns_id):
			address = candidate
			if not address.contains(":"):
				break
	clear_lookup()
	connecting = false
	if address.is_empty():
		connection_problem(Menu.Prefs.phrase("DNS failed. Try IP:port.", "DNS gagal. Coba IP:port.", "DNS失敗。IP:ポートを入力してください。"))
	else:
		join_host(address, target_port)

func poll_discovery():
	discovery.poll(host,is_instance_valid(stage),members.size() >= PublicRooms.MAX_PLAYERS)
	if host:
		return
	var port := PublicRooms.BASE_PORT+public_index
	match discovery.outcome:
		"H":
			start_host(port)
		"J":
			var address := discovery.address
			stop_discovery()
			join_host(address,port)
		"B":
			connection_problem("Ronde sedang berlangsung. Pilih server lain atau coba lagi nanti.")
		"F":
			connection_problem("Server penuh. Pilih server lain.")
		"E":
			connection_problem("Server tidak merespons. Pilih server lain atau coba lagi.")

func stop_discovery():
	if discovery != null:
		discovery.close()
		discovery = null

func start_host(port: int):
	if peer != null:
		return
	var connection := ENetMultiplayerPeer.new()
	var capacity := MAX_GUESTS
	if public_index >= 0:
		capacity = PublicRooms.MAX_PLAYERS-(0 if dedicated else 1)
	var error := connection.create_server(port,capacity)
	if error != OK:
		var reason := "Host gagal membuka port %d. %s" % [port,error_string(error)]
		if dedicated:
			push_error(reason)
			get_tree().quit(1)
		else:
			connection_problem(reason)
		return
	peer = connection
	host = true
	in_room = true
	if dedicated:
		print("Hushline %s ready on UDP %d" % [PublicRooms.NAMES[public_index],port])
	else:
		members[SERVER] = public_index < 0
		store_loadout(SERVER,local_survivor,killer_profile,local_preference)
	killer_id = SERVER
	address_text = host_address(port) if public_index < 0 else "Wi-Fi lokal"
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
		connection_problem("Masukkan alamat IP atau nama host yang valid.")
		return
	var connection := ENetMultiplayerPeer.new()
	var error := connection.create_client(address,port)
	if error != OK:
		connection_problem("Tidak bisa bergabung. "+error_string(error))
		return
	peer = connection
	connecting = true
	connection_deadline = Time.get_ticks_msec()+CONNECT_TIMEOUT_MS
	multiplayer.multiplayer_peer = peer
	if public_index >= 0:
		address_text = "Internet" if internet_attempt else "Wi-Fi lokal"
		panel.show_public("Menghubungkan ke %s…" % PublicRooms.NAMES[public_index],true)
	else:
		address_text = "%s / UDP %d" % [address,port]
		panel.show_connection("Menghubungkan ke "+address_text,true)

func connection_problem(reason: String):
	var was_public := public_index >= 0
	reset_connection()
	room_layer.show()
	if was_public:
		panel.show_public(reason)
	else:
		panel.show_connection(reason)

func on_client_connected():
	if internet_attempt and connecting:
		awaiting_roster = true
		panel.show_public(Menu.Prefs.phrase("Connected. Waiting for lobby…", "Terhubung. Menunggu lobi…", "接続済み。ロビーを待っています…"), true)
	connection_deadline = Time.get_ticks_msec()+CONNECT_TIMEOUT_MS

func on_connection_failed():
	if not host and peer != null:
		if internet_attempt and awaiting_roster:
			connection_problem(Menu.Prefs.phrase("Connected, but no lobby data.", "Terhubung, tapi data lobi belum diterima.", "接続済みですがロビー情報が届きません。"))
		elif internet_attempt:
			connection_problem("UDP %d — " % target_port + Menu.Prefs.phrase("No server response", "Server tidak menjawab", "サーバー応答なし"))
		elif public_index >= 0:
			connection_problem("Server tidak dapat dijangkau atau sudah penuh.")
		else:
			connection_problem("Gagal terhubung. Periksa alamat dan port UDP host.")

func on_server_disconnected():
	if not host and peer != null:
		connection_problem("Koneksi terputus. Ronde yang sudah dimulai tidak bisa dimasuki.")

func on_peer_join(id: int):
	if not host:
		return
	if is_instance_valid(stage) or (public_index >= 0 and members.size() >= PublicRooms.MAX_PLAYERS):
		peer.disconnect_peer.call_deferred(id)
		return
	members[id] = false
	broadcast_room()

func on_peer_leave(id: int):
	if not host or not members.has(id):
		return
	members.erase(id)
	survivor_choices.erase(id)
	killer_choices.erase(id)
	guest_unlocks.erase(id)
	preferences.erase(id)
	skins.erase(id)
	if is_instance_valid(stage):
		stage.remove_peer(id)
		if dedicated and members.is_empty():
			stage.round_state.finish()
	else:
		if killer_id == id:
			killer_id = SERVER
		broadcast_room()

func leave():
	if is_instance_valid(stage):
		return
	var was_public := public_index >= 0
	var pending := connecting or discovery != null and not host
	reset_connection()
	if pending:
		if was_public:
			panel.show_public()
		else:
			panel.show_connection("Masukkan alamat IP host untuk bergabung.")
	else:
		room_layer.hide()
		online_closed.emit()

func reset_connection():
	clear_lookup()
	awaiting_roster = false
	internet_attempt = false
	attempted_host = ""
	stop_discovery()
	public_index = -1
	countdown = 0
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
	killer_choices.clear()
	guest_unlocks.clear()
	preferences.clear()
	skins.clear()
	killer_id = SERVER

func discard_stage():
	if is_instance_valid(stage):
		if not dedicated:
			Wallet.set_active(false)
		stage.conceal_view()
		remove_child(stage)
		stage.queue_free()
		stage = null
	arena_visible.emit(false)

func toggle_ready():
	if not in_room or is_instance_valid(stage):
		return
	if host:
		if public_index >= 0 and not dedicated:
			members[SERVER] = not members[SERVER]
			broadcast_room()
	else:
		ask_ready.rpc_id(SERVER,not members.get(multiplayer.get_unique_id(),false))

func next_killer():
	if not in_room or is_instance_valid(stage):
		return
	if public_index >= 0:
		local_preference = (local_preference+1)%PublicRooms.PREFERENCES.size()
		change_loadout()
	elif host:
		var ids := members.keys()
		ids.sort()
		killer_id = ids[(ids.find(killer_id)+1)%ids.size()]
		broadcast_room()

func next_survivor():
	if not in_room or is_instance_valid(stage):
		return
	local_survivor = Wallet.next_owned(local_survivor,Roster.SURVIVORS)
	change_loadout()

func next_character():
	if not in_room or is_instance_valid(stage) or (public_index < 0 and not host):
		return
	killer_profile = Wallet.next_owned(killer_profile,Roster.KILLERS)
	change_loadout()

func next_skin(killer: bool):
	if not in_room or is_instance_valid(stage): return
	var character := killer_profile if killer else local_survivor
	var ids := Wallet.available_skins(character,Wallet.purchased).keys()
	local_skins[character] = ids[(ids.find(local_skins.get(character,0))+1)%ids.size()]
	change_loadout()

func change_loadout():
	if host:
		store_loadout(SERVER,local_survivor,killer_profile,local_preference)
		broadcast_room()
	else:
		if public_index >= 0:
			members[multiplayer.get_unique_id()] = false
		send_loadout()
		update_room()

func send_loadout():
	Wallet.load_wallet()
	choose_loadout.rpc_id(SERVER,local_survivor,killer_profile,local_preference,
		local_skins.get(local_survivor,0),local_skins.get(killer_profile,0),Wallet.purchased)

func store_loadout(id: int, survivor: int, killer: int, preference: int):
	survivor_choices[id] = survivor
	if public_index >= 0:
		killer_choices[id] = killer
		preferences[id] = preference
		members[id] = false

@rpc("any_peer","call_remote","reliable")
func choose_loadout(survivor: int, killer: int, preference: int, survivor_skin: int, killer_skin: int, unlocks: Array):
	var sender := multiplayer.get_remote_sender_id()
	if not host or is_instance_valid(stage) or not members.has(sender):
		return
	if survivor not in Roster.SURVIVORS or killer not in Roster.KILLERS or preference not in PublicRooms.Preference.values():
		return
	skins[sender] = {
		survivor:survivor_skin if Wallet.available_skins(survivor,unlocks).has(survivor_skin) else 0,
		killer:killer_skin if Wallet.available_skins(killer,unlocks).has(killer_skin) else 0
	}
	guest_unlocks[sender] = Wallet.PRICES.keys().filter(func(id): return id in unlocks)
	if Wallet.PRICES.has(survivor) and survivor not in guest_unlocks[sender]:
		survivor = 0
	if Wallet.PRICES.has(killer) and killer not in guest_unlocks[sender]:
		killer = 1
	store_loadout(sender,survivor,killer,preference)
	if public_index >= 0:
		broadcast_room()

func ready_to_start() -> bool:
	return members.size() >= 2 and members.values().all(func(ready): return ready)

func broadcast_room(message := ""):
	if public_index >= 0:
		if not ready_to_start():
			countdown = 0.0
		else:
			if countdown <= 0.0:
				countdown = PublicRooms.COUNTDOWN
			message = "Ronde dimulai dalam %d detik…" % ceili(countdown)
	update_room(message)
	for id in members:
		if guest_connected(id):
			receive_room.rpc_id(id,members,killer_id,killer_profile,message,public_index,preferences)

func guest_connected(id: int) -> bool:
	if id == SERVER or peer == null:
		return false
	var connection := peer.get_peer(id)
	return connection != null and connection.get_state() == ENetPacketPeer.STATE_CONNECTED

func update_room(message := ""):
	if not dedicated:
		for character in [local_survivor,killer_profile]:
			var button = panel.survivor_skin if character == local_survivor else panel.killer_skin
			var options := Wallet.available_skins(character,Wallet.purchased)
			button.text = "Skin  /  %s    ›" % options.get(local_skins.get(character,0),"Default")
		panel.show_room(host,members,multiplayer.get_unique_id(),killer_id,killer_profile,address_text,
			message,local_survivor,public_index,local_preference,preferences)

func start_match():
	if not host or is_instance_valid(stage) or not ready_to_start():
		return
	var roles: Dictionary = {}
	if public_index >= 0:
		var assignment := PublicRooms.draw(members,preferences,survivor_choices,killer_choices)
		killer_id = assignment.killer
		roles = assignment.roles
	else:
		for id in members:
			var selected := killer_profile
			if id == killer_id and Wallet.PRICES.has(selected):
				if (id==SERVER and not Wallet.owns(selected)) or (id!=SERVER and selected not in guest_unlocks.get(id,[])):
					selected = 1
			roles[id] = selected if id==killer_id else survivor_choices.get(id,0)
	epoch += 1
	open_match(roles,killer_id)
	for id in members:
		if guest_connected(id):
			begin_round.rpc_id(id,epoch,roles,killer_id,arena_index)

func open_match(roles: Dictionary, selected_killer: int):
	local_eliminated = false
	snapshot_left = 0.0
	shown_seconds = int(Round.ROUND_SECONDS)
	var match_stage := Match.new()
	match_stage.authoritative = host
	match_stage.local_peer = 0 if dedicated else multiplayer.get_unique_id()
	match_stage.roles = roles
	match_stage.arena_index = arena_index
	match_stage.local_skin = local_skins.get(roles.get(match_stage.local_peer,-1),0)
	for peer in skins:
		match_stage.skins[peer] = skins[peer].get(roles.get(peer,-1),0)
	match_stage.killer_peer = selected_killer
	stage = match_stage
	add_child(match_stage)
	if not dedicated:
		Wallet.set_active(true)
	if host:
		stage.resolved.connect(on_round_resolved)
		stage.eliminated.connect(on_eliminated)
		stage.glitch_for.connect(on_glitch)
		stage.points_for.connect(on_points)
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
	Wallet.set_active(false)
	preload("res://gameplay/SurvivorRagdoll.gd").red_screen(get_viewport())
	local_eliminated = true
	stage.conceal_view()
	arena_visible.emit(false)
	room_layer.show()
	panel.show_wait(shown_seconds)

func on_glitch(id: int, duration: float, coverage: float):
	if members.has(id) and guest_connected(id):
		notify_glitch.rpc_id(id,epoch,duration,coverage)

func on_points(amount: int, id: int):
	if id == SERVER and not dedicated:
		Wallet.add(amount)
	elif members.has(id) and guest_connected(id):
		receive_points.rpc_id(id,epoch,amount)

@rpc("authority","call_remote","reliable")
func receive_points(id: int, amount: int):
	if id==epoch and is_instance_valid(stage):
		Wallet.add(amount)

func on_round_resolved(killer_won: bool):
	end_host_round.call_deferred(killer_won)

func end_host_round(killer_won: bool):
	if not host or not is_instance_valid(stage):
		return
	var message: String = stage.round_state.winner(killer_won)
	for id in members:
		if stage.roles.has(id) and (id==killer_id)==killer_won:
			on_points(155 if killer_won else 125,id)
		if guest_connected(id):
			finish_round.rpc_id(id,epoch,message)
	discard_stage()
	if not members.has(killer_id):
		killer_id = SERVER
	for id in members:
		members[id] = id==SERVER and public_index < 0
	broadcast_room(message)
	if not dedicated:
		room_layer.show()

func _physics_process(delta: float):
	if dns_id != IP.RESOLVER_INVALID_ID:
		poll_lookup()
		return
	if discovery != null:
		poll_discovery()
	if connecting and Time.get_ticks_msec() >= connection_deadline:
		on_connection_failed()
	if not is_instance_valid(stage):
		if host and countdown > 0:
			var previous := ceili(countdown)
			countdown = maxf(0.0,countdown-delta)
			if countdown <= 0.0:
				start_match()
			elif ceili(countdown) != previous:
				broadcast_room()
		return
	if host:
		snapshot_left -= delta
		if snapshot_left <= .00001 and not stage.round_state.ended:
			snapshot_left += SNAPSHOT_RATE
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
	send_motion.rpc_id(SERVER,epoch,touch.movement(),touch.sprint_pressed(),
		touch.crouch_pressed(),yaw,touch.shiftlock)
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
	if touch.fourthcast:
		send_ability.rpc_id(SERVER,epoch,3,yaw)
		touch.fourthcast = false

@rpc("any_peer","call_remote","reliable")
func ask_ready(value: bool):
	if not host or is_instance_valid(stage):
		return
	var sender := multiplayer.get_remote_sender_id()
	if members.has(sender) and survivor_choices.has(sender):
		members[sender] = value
		broadcast_room()

@rpc("authority","call_remote","reliable")
func receive_room(roster: Dictionary, selected_killer: int, character: int, message: String, room: int, choices: Dictionary):
	if room != public_index:
		connection_problem.call_deferred("Pilih mode dan server yang sama dengan host.")
		return
	var new_member := not in_room
	var killer_changed := public_index < 0 and killer_profile != character
	members = roster
	preferences = choices
	killer_id = selected_killer
	if public_index < 0:
		killer_profile = character
	if new_member:
		awaiting_roster = false
		connecting = false
		in_room = true
		if internet_attempt and public_address.is_empty():
			PublicRooms.remember_host(attempted_host)
	if new_member or killer_changed:
		send_loadout()
	update_room(message)

@rpc("authority","call_remote","reliable")
func begin_round(id: int, roles: Dictionary, selected_killer: int, selected_arena: int):
	if is_instance_valid(stage) or not roles.has(multiplayer.get_unique_id()):
		return
	epoch = id
	arena_index = clampi(selected_arena,0,preload("res://maps/Arenas.gd").MAPS.size()-1)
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
	# The room update is a separate reliable packet, so do not expose
	# previous-round readiness while waiting for it.
	for member in members:
		members[member] = member==SERVER and public_index < 0
	update_room(message)
	room_layer.show()
