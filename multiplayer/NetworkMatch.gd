extends Node3D

signal eliminated(peer_id: int)
signal resolved(killer_won: bool)
signal glitch_for(peer_id: int, duration: float, coverage: float)
signal points_for(amount: int, peer_id: int)

const View := preload("res://systems/FighterView.gd")
const Hunter := preload("res://gameplay/KillerBrain.gd")
const Arenas := preload("res://maps/Arenas.gd")
var arena_index := 0
var local_skin := 0
var skins := {}
const GlassHouse := preload("res://maps/NewGlassHouses.gd")
const Routes := preload("res://maps/ArenaRoutes.gd")
const Fighter := preload("res://gameplay/PlayerController.gd")
const Bot := preload("res://gameplay/TrainingSurvivor.gd")
const Round := preload("res://systems/SurvivalRound.gd")
const Roster := preload("res://characters/Roster.gd")
const ProxyAvatar := preload("res://multiplayer/AvatarReplica.gd")
const RemoteInput := preload("res://multiplayer/RemoteInput.gd")
const Visuals := preload("res://scripts/EffectVisuals.gd")

var authoritative := false
var local_peer := 1
var roles: Dictionary
var killer_peer := 1
var hud := preload("res://UI/Touch.gd").new()
var stats := preload("res://UI/SurvivalHud.gd").new()
var round_state: Node
var rochas_red_sky := false
var routes: RefCounted
var layer := CanvasLayer.new()
var fighters: Dictionary = {}
var replicas: Dictionary = {}
var effects: Dictionary = {}
var idle_inputs: Dictionary = {}
var survivors_left := 4
var view_active := true
var pivot: Node3D
var camera_anchor: Node3D
var killer_won := false
var hunter_brain
var objectives := preload("res://gameplay/RelayObjectives.gd").new()
var night := false
var last_tick := -1
const Terror := preload("res://audio/TerrorMusic.gd")
var terror := Terror.new()
var remote_threat := INF
var remote_chase := false
var spirit_offset := Vector3.ZERO
var remote_music_killer := ""
var remote_lms := ""

func show_loading():
	var panel := preload("res://UI/LoadingPanel.gd").new()
	panel.layer = 100
	add_child(panel)
	await panel.stage("Map & textures  /  "+Arenas.NAMES[arena_index],35)
	panel.update_progress("Characters",65)
	while not authoritative and not replicas.has(local_peer):
		await get_tree().process_frame
	await panel.stage("Rendering & shadows",90)
	panel.queue_free()

func _ready():
	if local_peer != 0 and DisplayServer.get_name() != "headless":
		show_loading()
	add_child(terror)
	add_child(objectives)
	var map: Node3D = Arenas.MAPS[arena_index].new()
	add_child(map)
	objectives.install(map)
	if local_peer != 0:
		var dev := preload("res://UI/DevOverlay.gd").new()
		dev.online = true
		add_child(dev)
	add_child(layer)
	layer.add_child(hud)
	layer.add_child(stats)
	stats.show_clock(int(Round.ROUND_SECONDS))
	if authoritative:
		routes = Routes.new(map)
		spawn_server_cast()
		round_state = Round.new()
		add_child(round_state)
		round_state.clock_changed.connect(stats.show_clock)
		round_state.finished.connect(func(): resolved.emit(killer_won))
	else:
		configure_client_view()
	if local_peer == 0:
		view_active = false
		layer.hide()
		hud.set_process_input(false)
	elif not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func spawn_server_cast():
	var starts := preload("res://maps/TeamSpawns.gd").new()
	var killer = make_fighter(killer_peer,int(roles[killer_peer]),starts.killers[0])
	killer.routes = routes
	# Private rooms fill the original four survivor slots. Public rooms
	# already include their randomly assigned bots in the authoritative draw.
	var fill_id := -1
	while roles.size() < 5:
		while roles.has(fill_id):
			fill_id -= 1
		roles[fill_id] = Roster.SURVIVORS.pick_random()
	survivors_left = roles.size()-1
	var spawns := starts.survivors
	var slot := 0
	for id in roles:
		if id == killer_peer:
			continue
		if id > 0:
			make_fighter(id,roles[id],spawns[slot])
		else:
			var bot := Bot.new()
			bot.profile = Roster.PROFILES[roles[id]]
			bot.position = spawns[slot]
			bot.show_reveals = local_peer==killer_peer
			bot.brain.routes = routes
			bot.brain.threat = killer
			bot.brain.replan_left = .07*slot
			add_child(bot)
			fighters[id] = bot
			bot.health.depleted.connect(on_depleted.bind(id))
		slot += 1
	if killer_peer < 0:
		hunter_brain = Hunter.new()
		hunter_brain.actor = killer
		hunter_brain.routes = routes
		add_child(hunter_brain)

func make_fighter(id: int, profile_index: int, at: Vector3):
	var profile: Resource = Roster.PROFILES[profile_index]
	var actor = load(profile.get_meta("controller")).new() if Roster.is_killer(profile_index) else Fighter.new()
	actor.position = at
	actor.profile = profile
	actor.local_input = id == local_peer
	actor.show_reveals = local_peer==killer_peer
	actor.controls = hud if actor.local_input else RemoteInput.new()
	actor.collision_layer = 2
	actor.collision_mask = 3
	add_child(actor)
	fighters[id] = actor
	if id>0:
		actor.points_earned.connect(func(amount): points_for.emit(amount,id))
	skins[id] = local_skin if actor.local_input else int(skins.get(id,0))
	var max_skin: int = 2 + preload("res://systems/PlayerPoints.gd").EXTRA_SKINS.get(profile_index,[]).size()
	if skins[id] < 0 or skins[id] > max_skin: skins[id] = 0
	actor.avatar.apply_skin(skins[id])
	if skins[id] >= 3: actor.meshes = actor.avatar.find_children("*","MeshInstance3D",true,false)
	if actor.local_input:
		hud.turned.connect(actor.look)
	if not Roster.is_killer(profile_index):
		actor.add_to_group("survivor_target")
		actor.health.depleted.connect(on_depleted.bind(id))
	actor.condition.glitch.connect(func(duration,coverage): glitch_for.emit(id,duration,coverage))
	return actor

func configure_client_view():
	var profile_index: int = roles[local_peer]
	if Roster.is_killer(profile_index):
		hud.configure_killer(Roster.PROFILES[profile_index].get_meta("skill_labels"))
	else:
		hud.cooldown = 0
		hud.ghost_cooldown = 0
		hud.configure_survivor(Roster.PROFILES[profile_index].get_meta("survivor_labels"))
	camera_anchor = Node3D.new()
	# Replicas and camera share a render-time clock instead of interpolating twice.
	camera_anchor.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera_anchor.position = GlassHouse.HUNTER_SPAWN if Roster.is_killer(profile_index) else GlassHouse.SURVIVOR_SPAWN
	add_child(camera_anchor)
	pivot = Node3D.new()
	var view_factor := float(Roster.PROFILES[profile_index].get_meta("visual_height",1.9))/1.9
	pivot.position.y = 1.56 * view_factor
	pivot.rotation.x = -.22
	camera_anchor.add_child(pivot)
	var boom := SpringArm3D.new()
	boom.spring_length = 3.5 * view_factor
	boom.margin = .15
	boom.collision_mask = 1
	pivot.add_child(boom)
	var camera := Camera3D.new()
	boom.add_child(camera)
	camera.current = true
	hud.turned.connect(look)

func look(relative: Vector2):
	relative *= float(preload("res://systems/GameSettings.gd").value("sensitivity"))
	pivot.rotation.y = wrapf(pivot.rotation.y-relative.x*.005,-PI,PI)
	pivot.rotation.x = clampf(pivot.rotation.x-relative.y*.005,-1.1,.32)

func _unhandled_input(event: InputEvent):
	if not authoritative and view_active and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		look(event.relative)

func _process(_delta: float):
	if not view_active:
		terror.update_music(INF,false,_delta)
		return
	if authoritative:
		var listener = fighters.get(local_peer)
		var killer = fighters.get(killer_peer)
		var target = Terror.music_survivor(listener,killer,fighters.values())
		var distance := Terror.threat_distance(target,killer)
		var music_name := Terror.killer_name(killer) if not round_state.ended else ""
		var lms := Terror.last_survivor_theme(round_state,killer,fighters.values())
		terror.update_music(distance,Terror.chase_started(target,killer,distance),_delta,music_name,lms)
	else:
		terror.update_music(remote_threat,remote_chase,_delta,remote_music_killer,remote_lms)
	if authoritative:
		if not fighters.has(local_peer):
			return
		var local = fighters[local_peer]
		View.show_local(local,stats)
		View.local_marks(local,fighters.values(),round_state.lms_reveal_left > 0)
		stats.banner.text = round_state.banner(fighters[killer_peer].profile.resource_name)
		if local_peer == killer_peer:
			stats.show_remaining_targets(survivors_left)
		else:
			stats.show_health(local.health.current,local.health.maximum)
	else:
		for replica in replicas.values():
			replica.advance(_delta)
		for effect in effects.values():
			if is_instance_valid(effect) and effect.has_method("animate"):
				effect.animate(6.3,_delta)
		if not replicas.has(local_peer):
			return
		var avatar = replicas[local_peer]
		camera_anchor.position = avatar.position+spirit_offset
		pivot.position.y = 1.56*avatar.model.scale.y*float(avatar.profile.get_meta("visual_height",1.9))/1.9
		pivot.get_child(0).position.x = move_toward(pivot.get_child(0).position.x,.65 if hud.shiftlock else 0.0,_delta*6.0)

func _physics_process(delta: float):
	if not authoritative or round_state.ended:
		return
	var survivors: Array = []
	for id in fighters:
		if id > 0 and id != killer_peer:
			survivors.append(fighters[id])
	objectives.step(delta,survivors,round_state)
	if view_active and local_peer != killer_peer:
		stats.objective.text = objectives.caption()
	for id in idle_inputs:
		idle_inputs[id] += delta
		if idle_inputs[id] > .35 and fighters.has(id):
			var remote_controls = fighters[id].controls
			remote_controls.stick = Vector2.ZERO
			remote_controls.fast = false

func set_motion(sender: int, axis: Vector2, fast: bool, low: bool, yaw: float, shiftlock := false):
	if not authoritative or not fighters.has(sender) or round_state.ended:
		return
	var actor = fighters[sender]
	if not actor.alive or not axis.is_finite() or not is_finite(yaw):
		return
	idle_inputs[sender] = 0.0
	actor.controls.stick = axis.limit_length()
	actor.controls.fast = fast
	actor.controls.low = low
	actor.controls.shiftlock = shiftlock
	actor.pivot.rotation.y = wrapf(yaw,-PI,PI)

func queue_ability(sender: int, slot: int, yaw: float):
	if not authoritative or not fighters.has(sender) or round_state.ended or not is_finite(yaw):
		return
	var actor = fighters[sender]
	if not actor.alive:
		return
	if sender == killer_peer:
		var times = actor.displayed_times() if actor.has_method("displayed_times") else actor.timers
		if slot < 0 or slot >= times.size():
			return
		var throw_ready: bool = slot == 0 and actor.has_method("can_throw") and actor.can_throw()
		if times[slot] > .00001 and not throw_ready:
			return
		if slot not in actor.controls.killer_requests:
			actor.controls.killer_requests.append(slot)
	else:
		var cooldowns: PackedFloat32Array = actor.ability.cooldowns()
		if slot < 0 or slot >= cooldowns.size() or cooldowns[slot] > .00001:
			return
		match slot:
			0: actor.controls.cast = true
			1: actor.controls.ghostcast = true
			2: actor.controls.colacast = true
			3: actor.controls.fourthcast = true
	actor.pivot.rotation.y = wrapf(yaw,-PI,PI)

func on_depleted(id: int):
	if round_state.ended:
		return
	var victim = fighters[id]
	var doll := preload("res://gameplay/SurvivorRagdoll.gd").spawn(self,victim.profile,victim.avatar.global_transform)
	doll.add_to_group("network_effect")
	doll.set_meta("effect","ragdoll")
	doll.set_meta("profile_index",roles[id])
	var killer = fighters[killer_peer]
	if killer_peer>0 and victim.health.killed_by_killer:
		points_for.emit(25,killer_peer)
	if killer.has_method("record_death"):
		killer.record_death(fighters[id].position)
	if id > 0:
		fighters[id].eliminate()
		eliminated.emit(id)
	survivors_left -= 1
	round_state.update_survivors(survivors_left,true)
	if survivors_left == 0:
		killer_won = true
		round_state.finish()

func remove_peer(id: int):
	if not authoritative or round_state.ended or not fighters.has(id):
		return
	var actor = fighters[id]
	var alive: bool = actor.alive
	fighters.erase(id)
	idle_inputs.erase(id)
	actor.eliminate()
	actor.queue_free()
	if id == killer_peer:
		# Survivors may process once before Session discards the arena.
		for remaining in fighters:
			if remaining < 0:
				fighters[remaining].ai_enabled = false
		round_state.finish()
	elif alive:
		survivors_left -= 1
		round_state.update_survivors(survivors_left)
		if survivors_left == 0:
			killer_won = true
			round_state.finish()

func conceal_view():
	view_active = false
	layer.hide()
	hud.set_process_input(false)
	hide()
	if authoritative and fighters.has(local_peer):
		var own = fighters[local_peer]
		own.set_process_unhandled_input(false)
		own.camera.current = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func world_effects() -> Array:
	var rows: Array = []
	for node in get_tree().get_nodes_in_group("network_effect"):
		if is_ancestor_of(node) and not node.is_queued_for_deletion():
			rows.append([node.get_instance_id(),node.get_meta("effect"),node.global_transform,node.health.current if node.get_meta("effect") in ["zombie","hack_zombie"] else node.get_meta("profile_index",0)])
			if node.get_meta("effect") == "decoy":
				rows[-1].append([node.health.current,node.health.maximum,node.stamina.current,node.stamina.maximum])
			elif node.get_meta("effect") == "rochas_spikes":
				rows[-1].append(node.positions)
	return rows

func snapshot_for(id: int) -> Array:
	var rows: Array = []
	var own = fighters[id]
	var marks := View.marked(own,fighters.values(),round_state.lms_reveal_left > 0)
	for fighter_id in fighters:
		var actor = fighters[fighter_id]
		if actor.health.current <= 0:
			continue
		var speed := Vector2(actor.velocity.x,actor.velocity.z).length()
		var attack_pose := 1.0
		if fighter_id == killer_peer:
			attack_pose = actor.swing_progress()
		elif actor.ability.has_method("attack_pose"):
			attack_pose = actor.ability.attack_pose()
		rows.append([fighter_id,roles[fighter_id],actor.global_position,
			actor.avatar.rotation.y,speed,actor.avatar.scale.y,attack_pose,
			marks.has(actor),actor.condition.is_invisible(),actor.get("golem") == true,actor.condition.stun_left > 0,skins.get(fighter_id,0),
			actor.health.current,actor.health.maximum,actor.stamina.current,actor.stamina.maximum,
			actor.get("grab_left") != null and actor.avatar.reaching,actor.avatar.scale.x])
		if actor.has_method("displayed_times"):
			rows[-1].append_array([actor.mimic,actor.return_left,actor.avatar.bursts])
	var skill = own if id == killer_peer else own.ability
	var cooldowns: PackedFloat32Array = (own.displayed_times() if own.has_method("displayed_times") else own.timers) if id == killer_peer else skill.cooldowns()
	if own.has_method("display_cooldowns"):
		cooldowns = own.display_cooldowns()
	var portal_count: int = own.live_portal_count() if own.has_method("live_portal_count") else -1
	var slowed: bool = skill.windup_left>0 or own.condition.slow_left>0 or (own.ability!=null and own.ability.hearing)
	var killer = fighters[killer_peer]
	var music_target = Terror.music_survivor(own,killer,fighters.values())
	var distance := Terror.threat_distance(music_target,killer)
	return [rows,ceili(round_state.time_left),survivors_left,own.health.current,cooldowns,
		slowed,own.condition.is_invisible(),own.health.burn_ticks>0,portal_count,
		own.stamina.current,own.ability!=null and own.ability.boost_left>0,own.condition.is_stunned(),
		own.condition.blind_left,skill.casting,skill.windup_left,View.status(own),Engine.get_physics_frames(),
		own.stamina.maximum,own.active_labels() if own.has_method("active_labels") else PackedStringArray(),objectives.caption(),
		round_state.banner(killer.profile.resource_name),night,distance,Terror.chase_started(music_target,killer,distance),
		Terror.killer_name(killer) if not round_state.ended else "",
		Terror.last_survivor_theme(round_state,killer,fighters.values()),own.condition.darkness_left,has_red_sky(),own.condition.flash_left,own.ability.spirit.position-own.position if own.ability and own.ability.get("spirit")!=null else Vector3.ZERO]

func has_red_sky() -> bool:
	if not authoritative:
		return rochas_red_sky
	var killer = fighters.get(killer_peer)
	return is_instance_valid(killer) and killer.has_method("finale_active") and killer.finale_active()

func apply_snapshot(state: Array, effect_rows: Array):
	if not view_active or state[16] <= last_tick:
		return
	last_tick = state[16]
	spirit_offset = state[29] if state.size()>29 else Vector3.ZERO
	if state.size()>27:
		rochas_red_sky = state[27]
	if state.size()>23:
		remote_threat = state[22]
		remote_chase = state[23]
	if state.size()>25:
		remote_music_killer = state[24]
		remote_lms = state[25]
	if state.size()>21:
		stats.banner.text = state[20]
		night = state[21]
	var alive_ids: Dictionary = {}
	for row in state[0]:
		var id: int = row[0]
		alive_ids[id] = true
		if not replicas.has(id):
			var replica := ProxyAvatar.new()
			replica.profile = Roster.PROFILES[row[1]]
			add_child(replica)
			replicas[id] = replica
		replicas[id].apply_pose(row,last_tick)
	for id in replicas.keys():
		if not alive_ids.has(id):
			replicas[id].queue_free()
			replicas.erase(id)
	apply_effects(effect_rows)
	survivors_left = state[2]
	stats.show_clock(state[1])
	stats.show_status(state[5],state[6],state[7],state[11])
	var profile: Resource = Roster.PROFILES[roles[local_peer]]
	stats.show_stamina(state[9],state[10],state[17] if state.size()>17 else profile.get_meta("stamina",100.0))
	if state.size()>18 and not state[18].is_empty() and hud.killer_labels != state[18]:
		hud.configure_killer(state[18])
	var labels: PackedStringArray = hud.killer_labels if local_peer == killer_peer else hud.survivor_labels
	var slot: int = state[13]
	stats.show_effects(state[12],labels[slot] if slot>=0 and slot<labels.size() else "",state[14],state[15],state[26] if state.size()>26 else 0.0,state[28] if state.size()>28 else 0.0)
	if local_peer == killer_peer:
		stats.show_remaining_targets(survivors_left)
		hud.show_cooldowns(state[4])
		hud.show_portals(state[8])
	else:
		if state.size()>19:
			stats.objective.text = state[19]
		stats.show_health(state[3],profile.get_meta("hp",100))
		View.survivor_cooldowns(hud,state[4])

func apply_effects(rows: Array):
	var active: Dictionary = {}
	for row in rows:
		var id: int = row[0]
		active[id] = true
		if not effects.has(id):
			var effect: Node3D
			if row[1] == "ragdoll":
				effect = preload("res://gameplay/SurvivorRagdoll.gd").spawn(self,Roster.PROFILES[row[3]],row[2])
			elif row[1] == "decoy":
				var profile: Resource = Roster.PROFILES[0]
				effect = load(profile.get_meta("model")).new()
				add_child(effect)
				effect.dress(profile)
				var bars := preload("res://UI/FighterBars.gd").new()
				bars.name = "FighterBars"
				effect.add_child(bars)
			elif row[1] in ["lantern","violet_lantern","lighttorch","spirit"]:
				effect = preload("res://characters/Deivy.gd").prop(row[1])
				add_child(effect)
			elif row[1] in ["elixir","medicated","slice","shot","shockwave"]:
				effect = load("res://scripts/SurvivorEffects.gd").build(row[1])
				add_child(effect)
			elif String(row[1]).begins_with("rochas_"):
				effect = preload("res://scripts/RochasVisual.gd").build(row[1])
				add_child(effect)
			else:
				effect = Visuals.build(row[1])
				add_child(effect)
			effects[id] = effect
		if row[1] != "ragdoll":
			effects[id].global_transform = row[2]
		if row[1] in ["zombie","hack_zombie"]:
			effects[id].set_hp(row[3])
		if row[1] == "decoy" and row.size() > 4:
			var values: Array = row[4]
			effects[id].get_node("FighterBars").set_values(values[0],values[1],values[2],values[3])
		elif row[1] == "rochas_spikes" and row.size()>4:
			effects[id].show_positions(row[4])
	for id in effects.keys():
		if not active.has(id):
			if is_instance_valid(effects[id]):
				effects[id].queue_free()
			effects.erase(id)
