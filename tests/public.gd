extends SceneTree

var checkpoint_dir: String
var failures := 0
var game
var net

func _initialize():
	run.call_deferred()

func check(value: bool, description: String):
	if value:
		print("PASS ",description)
	else:
		failures += 1
		push_error(description)

func publish(label: String):
	var file := FileAccess.open(checkpoint_dir.path_join(label),FileAccess.WRITE)
	file.store_string(label)

func seen(label: String) -> bool:
	return FileAccess.file_exists(checkpoint_dir.path_join(label))

func until(predicate: Callable, description: String, seconds := 12.0) -> bool:
	var deadline := Time.get_ticks_msec()+int(seconds*1000)
	while not predicate.call() and Time.get_ticks_msec()<deadline:
		await process_frame
	var passed: bool = predicate.call()
	check(passed,description)
	return passed

func run():
	var args := OS.get_cmdline_user_args()
	checkpoint_dir = args[1]
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.multiplayer_button.pressed.emit()
	net = game.network
	var panel = net.panel
	if args[0]=="host":
		check(panel.private_button.visible and panel.public_button.visible and not panel.address.visible,"multiplayer opens on mode selection")
		panel.private_button.pressed.emit()
		check(panel.address.visible and panel.port.visible,"private exposes host IP and port")
		panel.leave_button.pressed.emit()
	panel.public_button.pressed.emit()
	if args[0] in ["host","guest"]:
		panel.public_transport.item_selected.emit(1)
	if args[0]=="host":
		check(panel.room_buttons.size()==4 and panel.room_buttons[3].text=="Termos" and not panel.address.visible and not panel.port.visible,"public has four rooms and no IP or port controls")
		panel.room_buttons[2].pressed.emit()
		panel.leave_button.pressed.emit()
		check(not net.discovery and not net.peer and panel.room_buttons[0].visible,"Ultra scan cancellation closes discovery")
	match args[0]:
		"host":
			await host_case()
		"guest":
			await guest_case()
		"dedicated":
			await dedicated_case(args[2])
	net.reset_connection()
	quit(failures)

func host_case():
	net.panel.room_buttons[0].pressed.emit()
	if not await until(func(): return net.in_room and net.host,"first Alpha player hosts automatically"):
		return
	publish("listening")
	net.panel.killer_button.pressed.emit()
	net.panel.survivor_button.pressed.emit()
	net.panel.survivor_button.pressed.emit()
	net.panel.ready_button.pressed.emit()
	if not await until(func(): return net.countdown>0,"two ready players trigger public countdown"):
		return
	net.panel.ready_button.pressed.emit()
	check(net.countdown==0 and not net.stage,"unready cancels countdown")
	net.panel.ready_button.pressed.emit()
	if not await until(func(): return is_instance_valid(net.stage),"public auto-starts without a host start action"):
		return
	var stage = net.stage
	var guest: int = net.members.keys().filter(func(id): return id!=1)[0]
	check(stage.roles[1]==4 and stage.roles[guest]==2 and stage.killer_peer==guest,"guest killer preference and host Caretaker respected")
	check(stage.fighters.size()==10 and stage.survivors_left==9 and stage.fighters.keys().filter(func(id): return id<0).size()==8,"two humans get eight bots")
	if not await until(func(): return seen("replicas"),"guest synchronizes all fighters"):
		return
	stage.round_state.time_left = .02
	if not await until(func(): return not is_instance_valid(net.stage),"public host returns to room"):
		return
	net.panel.ready_button.pressed.emit()
	if not await until(func(): return is_instance_valid(net.stage),"public rematch starts"):
		return
	check(net.stage.killer_peer<0 and net.stage.hunter_brain!=null,"all-survivor preferences cause a bot killer draw")
	if await until(func(): return net.stage.fighters[guest].ability.hearing,"guest fourth ability runs on authoritative server"):
		publish("heard")
		await until(func(): return seen("done"),"guest confirms Hear toggle")

func guest_case():
	if not await until(func(): return seen("listening"),"Alpha is listening"):
		return
	net.panel.room_buttons[0].pressed.emit()
	if not await until(func(): return net.in_room and not net.host and net.members.size()==2,"another device discovers and joins Alpha automatically"):
		return
	check(net.panel.character_button.visible and net.panel.killer_button.visible and net.panel.survivor_button.visible,"guest controls both loadouts and preference")
	net.panel.killer_button.pressed.emit()
	net.panel.killer_button.pressed.emit()
	net.panel.character_button.pressed.emit()
	net.panel.ready_button.pressed.emit()
	if not await until(func(): return is_instance_valid(net.stage) and net.stage.replicas.size()==10,"guest receives ten avatars including eight bots"):
		return
	publish("replicas")
	if not await until(func(): return not is_instance_valid(net.stage),"guest returns for rematch"):
		return
	net.panel.killer_button.pressed.emit()
	net.panel.killer_button.pressed.emit()
	net.panel.ready_button.pressed.emit()
	if not await until(func(): return is_instance_valid(net.stage) and net.stage.replicas.size()==10,"bot killer match replicates"):
		return
	net.stage.hud.fourthcast = true
	if await until(func(): return seen("heard") and "MELAMBAT" in net.stage.stats.condition_label.text,"Noob Hear sends private status back"):
		net.stage.hud.fourthcast = true
		await until(func(): return "MELAMBAT" not in net.stage.stats.condition_label.text,"Noob cancels Hear without cooldown")
	publish("done")
	await create_timer(.25).timeout

func dedicated_case(index: String):
	net.public_address = ""
	net.panel.configured_host = ""
	net.panel.show_public()
	check(net.panel.public_endpoint.visible,"Internet page exposes server address without requiring a custom port")
	net.panel.public_endpoint.text = "localhost:65536"
	net.panel.room_buttons[3].pressed.emit()
	check(not net.connecting and net.peer == null, "reject invalid UDP port")
	net.panel.public_endpoint.text = "localhost:7781"
	net.panel.room_buttons[3].pressed.emit()
	net.panel.leave_button.pressed.emit()
	check(not net.connecting and net.dns_id == IP.RESOLVER_INVALID_ID and net.peer == null, "cancel Termos DNS lookup")
	net.panel.public_endpoint.text = preload("res://multiplayer/PublicRooms.gd").argument("public-host")
	net.panel.room_buttons[1].pressed.emit()
	if not await until(func(): return net.in_room and net.members.size()==9,"Beta dedicated room accepts nine players"):
		return
	check(not net.host and not net.members.has(1),"dedicated server consumes no player seat")
	check(net.address_text=="Internet" and net.discovery==null,"Internet reaches dedicated server directly without LAN discovery")
	net.panel.killer_button.pressed.emit()
	net.panel.ready_button.pressed.emit()
	if not await until(func(): return is_instance_valid(net.stage) and net.stage.replicas.size()==10,"dedicated client synchronizes the full match"):
		return
	check(net.stage.killer_peer==-1 and net.stage.survivors_left==9,"nine human survivors get one bot killer")
	publish("full_"+index)
	await until(func(): return all_joined(),"all nine users observe the same full room")

func all_joined() -> bool:
	for n in range(1,10):
		if not seen("full_"+str(n)):
			return false
	return true
