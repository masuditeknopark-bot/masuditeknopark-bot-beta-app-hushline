extends SceneTree

var checkpoint_dir: String
var port: int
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

func until(predicate: Callable, description: String, seconds := 8.0) -> bool:
	var deadline := Time.get_ticks_msec()+int(seconds*1000)
	while not predicate.call() and Time.get_ticks_msec()<deadline:
		await process_frame
	var passed: bool = predicate.call()
	check(passed,description)
	return passed

func run():
	var args := OS.get_cmdline_user_args()
	checkpoint_dir = args[1]
	port = int(args[2])
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.multiplayer_button.pressed.emit()
	net = game.network
	net.panel.private_button.pressed.emit()
	match args[0]:
		"host":
			await host_case()
		"guest":
			await guest_case()
		"host_full":
			await full_room_host()
		"guest_full":
			await full_room_guest(args[3])
	net.reset_connection()
	quit(failures)

func host_case():
	net.panel.port.value = port
	net.panel.host_button.pressed.emit()
	check(net.host and net.panel.start_button.disabled,"host opens room and waits for players")
	net.panel.character_button.pressed.emit()
	publish("host_open")
	if not await until(func(): return net.members.size()==2 and not net.panel.start_button.disabled,"guest Ready enables start"):
		return
	net.panel.start_button.pressed.emit()
	var stage = net.stage
	var id: int = net.members.keys().filter(func(key): return key!=1)[0]
	var survivor = stage.fighters[id]
	var killer = stage.fighters[1]
	check(stage.fighters.size()==5 and stage.survivors_left==4 and killer.profile.resource_name=="1x1x1x1",
		"host starts one killer versus four survivors with three fill bots")
	for actor_id in stage.fighters:
		if actor_id<0:
			stage.fighters[actor_id].ai_enabled = false
	var start: Vector3 = survivor.position
	if not await until(func(): return survivor.position.distance_to(start)>1.0,"server simulates guest movement from ENet inputs"):
		return
	if not await until(func(): return survivor.condition.is_invisible(),"server activates remote Ghostburger"):
		return
	var hidden_rows: Array = stage.snapshot_for(1)[0]
	check(hidden_rows.any(func(row): return row[0]==id and row[8]),"opponents receive the translucent survivor state")
	if not await until(func(): return seen("ghost_seen"),"guest receives authoritative Ghostburger state"):
		return
	survivor.condition.invisible_left = .02
	killer.position = Vector3(0,0,12)
	survivor.position = Vector3(0,0,10.3)
	killer.pivot.rotation.y = 0
	await create_timer(.14).timeout
	stage.hud.killer_requests.append(0)
	if not await until(func(): return survivor.health.current==75,"host validates Slash hit and damage"):
		return
	if not await until(func(): return seen("slash_seen"),"guest confirms health and reliable glitch"):
		return
	for bot_id in stage.fighters:
		if bot_id < 0:
			stage.fighters[bot_id].health.kill()
			break
	stage.hud.killer_requests.append(4)
	if not await until(func(): return seen("entity_seen"),"Entity4 replicated to guest"):
		return
	var previous: float = stage.round_state.time_left
	survivor.health.damage(100)
	check(stage.survivors_left==2 and is_equal_approx(stage.round_state.time_left,previous+35.0),
		"elimination adds 35 seconds on server")
	if not await until(func(): return seen("lock_seen"),"guest confirms lobby waits while server round continues"):
		return
	for bot in stage.fighters:
		if bot<0 and stage.fighters[bot].alive:
			stage.fighters[bot].health.kill()
			break
	check(stage.round_state.time_left==89,"server starts LMS for the last survivor")
	if not await until(func(): return seen("lms_seen"),"LMS timer arrives on guest"):
		return
	stage.round_state.time_left = .02
	if not await until(func(): return not is_instance_valid(net.stage) and seen("returned"),"timer winner synchronizes return to room"):
		return
	net.panel.killer_button.pressed.emit()
	for _attempt in 3:
		if net.killer_profile == 1:
			break
		net.panel.character_button.pressed.emit()
	net.panel.survivor_button.pressed.emit()
	check(net.killer_id==id and net.killer_profile==1,"host assigns guest as c00lkidd in rematch")
	publish("second_room")
	if not await until(func(): return not net.panel.start_button.disabled,"rematch requires guest readiness again"):
		return
	net.panel.start_button.pressed.emit()
	stage = net.stage
	killer = stage.fighters[id]
	survivor = stage.fighters[1]
	check(survivor.profile.resource_name=="Soldier","room keeps host survivor selection")
	for actor_id in stage.fighters:
		if actor_id<0:
			stage.fighters[actor_id].ai_enabled = false
	killer.position = Vector3(0,0,12)
	survivor.position = Vector3(0,0,9.4)
	await create_timer(.14).timeout
	publish("dash_ready")
	if not await until(func(): return survivor.health.current==68 and survivor.health.burn_amount==2,"server validates remote c00lkidd dash for 32 damage and burn I"):
		return
	if not await until(func(): return seen("dash_seen"),"guest receives authoritative Override cooldown"):
		return
	survivor.position = Vector3(0,0,12)
	killer.position = Vector3(0,0,10)
	survivor.pivot.rotation.y = 0
	await create_timer(.10).timeout
	stage.hud.cast = true
	if not await until(func(): return killer.condition.stun_left>2.8 and killer.condition.pending_slow==3.0,"Soldier Stab stuns remote killer and queues slow on server"):
		return
	if not await until(func(): return seen("stun_seen"),"guest sees synchronized stun"):
		return
	survivor.health.damage(100)
	check(net.local_eliminated and is_instance_valid(net.stage) and not net.stage.round_state.ended,
		"eliminated host keeps simulating the round for guests")
	stage.round_state.time_left = .02
	if not await until(func(): return seen("second_returned"),"second result reaches guest while host is eliminated"):
		return
	net.next_killer()
	publish("medic_room")
	if not await until(func(): return not net.panel.start_button.disabled,"Caretaker rematch ready"):
		return
	net.start_match()
	stage = net.stage
	killer = stage.fighters[1]
	survivor = stage.fighters[id]
	for actor_id in stage.fighters:
		if actor_id<0:
			stage.fighters[actor_id].ai_enabled = false
	killer.position = Vector3(0,0,9)
	survivor.position = Vector3(0,0,12)
	survivor.health.damage(25)
	publish("medic_start")
	if not await until(func(): return seen("mark_seen"),"guest sees Monitor outlines"):
		return
	check(not killer.highlighted and stage.snapshot_for(1)[0].all(func(row): return not row[7]),"Monitor keeps outlines private on host")
	if not await until(func(): return stage.stats.blindness.visible and killer.condition.is_stunned(),"guest Slice stuns and blinds host"):
		return
	if not await until(func(): return seen("dome_seen"),"remote Medicated heals and displays the dome"):
		return
	stage.round_state.finish()
	await until(func(): return seen("third_returned"),"third round exits cleanly")

func guest_case():
	if not await until(func(): return seen("host_open"),"host is listening"):
		return
	net.panel.address.text = "127.0.0.1"
	net.panel.port.value = port
	net.panel.join_button.pressed.emit()
	if not await until(func(): return net.in_room and net.members.size()==2,"guest joins with IP and retrieves roster"):
		return
	net.panel.ready_button.pressed.emit()
	if not await until(func(): return is_instance_valid(net.stage) and net.stage.replicas.size()==5,"guest loads arena and receives positions"):
		return
	var stage = net.stage
	var own_id := root.multiplayer.get_unique_id()
	var initial: Vector3 = stage.replicas[own_id].position
	stage.hud.stick = Vector2(0,-1)
	if not await until(func(): return stage.replicas[own_id].position.distance_to(initial)>1.1,"guest sees synchronized movement"):
		return
	stage.hud.stick = Vector2.ZERO
	stage.hud.fourthcast = true
	if not await until(func(): return "HEAR" in stage.stats.effects_label.text,"fourth skill travels through ENet to the server and back"):
		return
	stage.hud.fourthcast = true
	if not await until(func(): return stage.stats.effects_label.text=="","remote Hear can be canceled"):
		return
	stage.hud.ghostcast = true
	if not await until(func(): return stage.hud.ghost_cooldown>=22 and stage.replicas[own_id].translucent,"guest sees Ghostburger invisibility and cooldown"):
		return
	publish("ghost_seen")
	var observed_glitch := false
	var max_wait := Time.get_ticks_msec()+8000
	while (stage.stats.hp.text!="HP  75 / 100" or not observed_glitch) and Time.get_ticks_msec()<max_wait:
		observed_glitch = observed_glitch or not stage.hud.glitch_samples.is_empty()
		await process_frame
	check(stage.stats.hp.text=="HP  75 / 100" and observed_glitch,"guest receives Slash health and green effect")
	if failures > 0:
		return
	publish("slash_seen")
	if not await until(func(): return stage.effects.values().any(func(effect): return effect.has_method("set_hp") and "40 HP" in effect.badge.text),"guest sees summoned zombie with 40 HP"):
		return
	publish("entity_seen")
	if not await until(func(): return net.local_eliminated and net.room_layer.visible,"eliminated guest returns to room without restarting"):
		return
	game.enter_arena()
	check(not game.active and is_instance_valid(net.stage) and not net.panel.start_button.visible,
		"eliminated guest cannot start another match")
	publish("lock_seen")
	if not await until(func(): return net.shown_seconds in [88,89],"waiting guest receives LMS countdown"):
		return
	publish("lms_seen")
	if not await until(func(): return not is_instance_valid(net.stage) and net.panel.network_status.text=="The last Survivor wins",
		"guest sees round result from host"):
		return
	publish("returned")
	if not await until(func(): return seen("second_room"),"host updates rematch roles"):
		return
	net.panel.ready_button.pressed.emit()
	if not await until(func(): return is_instance_valid(net.stage) and seen("dash_ready"),"guest enters rematch as killer"):
		return
	check(net.stage.killer_peer==own_id and net.stage.hud.killer_labels[1]=="CORRUPT NATURE","remote killer receives c00lkidd controls")
	net.stage.pivot.rotation.y = 0
	net.stage.hud.killer_requests.append(2)
	if not await until(func(): return net.stage.hud.killer_cd[2]>=19,"remote cast returns server-authoritative cooldown"):
		return
	publish("dash_seen")
	if not await until(func(): return "STUN" in net.stage.stats.condition_label.text,"remote HUD receives Soldier stun"):
		return
	publish("stun_seen")
	if await until(func(): return not is_instance_valid(net.stage) and net.panel.network_status.text=="The Survivors wins",
		"guest receives second-round result after host elimination"):
		publish("second_returned")
	if not await until(func(): return seen("medic_room"),"private host assigns guest survivor again"):
		return
	net.next_survivor()
	net.next_survivor()
	net.toggle_ready()
	if not await until(func(): return is_instance_valid(net.stage) and seen("medic_start") and net.stage.stats.hp.text=="HP  65 / 90","guest Caretaker health matches profile"):
		return
	stage = net.stage
	check(stage.stats.energy.max_value==130,"remote HUD reads Caretaker stamina cap")
	stage.hud.ghostcast = true
	if not await until(func(): return stage.replicas.values().filter(func(actor): return actor.highlighted).size()==4,"Monitor marks exactly four other actors"):
		return
	publish("mark_seen")
	stage.hud.colacast = true
	if not await until(func(): return stage.hud.cola_cooldown>=19,"guest can use Slice in slot three"):
		return
	if not await until(func(): return stage.hud.cola_cooldown<=18,"Slice has finished its windup"):
		return
	stage.hud.cast = true
	if not await until(func(): return stage.stats.hp.text=="HP  70 / 90" and not stage.effects.is_empty(),"guest sees own healing + synchronized effect"):
		return
	publish("dome_seen")
	if await until(func(): return not is_instance_valid(net.stage),"guest leaves after third result"):
		publish("third_returned")

func full_room_host():
	net.start_host(port)
	publish("full_ready")
	if not await until(func(): return net.members.size()==5 and not net.panel.start_button.disabled,
		"room admits four ready guests"):
		return
	net.start_match()
	check(net.stage.fighters.size()==5 and net.stage.fighters.keys().all(func(id): return id>0),
		"full room spawns five humans and no bots")
	var synchronized := await until(func(): return seen("full_1") and seen("full_2") and seen("full_3") and seen("full_4"),
		"all four guests confirmed a synchronized full room")
	if synchronized:
		publish("full_release")
		await until(func(): return net.members.size()==1,"host handles all guests leaving the live room")

func full_room_guest(index: String):
	if not await until(func(): return seen("full_ready"),"full-room host is listening"):
		return
	net.join_host("127.0.0.1",port)
	if not await until(func(): return net.members.size()==5,"guest received the full roster"):
		return
	net.toggle_ready()
	if await until(func(): return is_instance_valid(net.stage) and net.stage.replicas.size()==5,
		"guest synchronized all five human avatars"):
		publish("full_"+index)
		await until(func(): return seen("full_release"),"room stays populated until every guest synchronizes")
