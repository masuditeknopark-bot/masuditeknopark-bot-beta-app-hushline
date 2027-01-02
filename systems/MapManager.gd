extends Node3D

signal survivor_eliminated(is_local: bool)
signal practice_cleared

const View := preload("res://systems/FighterView.gd")
const Arenas := preload("res://maps/Arenas.gd")
var custom := false
var mode := 0
var killers := []
var starts := preload("res://maps/TeamSpawns.gd").new()
var potato
var routes: RefCounted
var prepared_map: Node3D
var arena_index := 0
var local_skin := 0
const GlassHouse := preload("res://maps/NewGlassHouses.gd")
const DefaultController := preload("res://gameplay/PlayerController.gd")
const TrainingSurvivor := preload("res://gameplay/TrainingSurvivor.gd")
const ArenaRoutes := preload("res://maps/ArenaRoutes.gd")
const Hunter := preload("res://gameplay/KillerBrain.gd")
const Roster := preload("res://characters/Roster.gd")
const RemoteInput := preload("res://multiplayer/RemoteInput.gd")
const SurvivalHud := preload("res://UI/SurvivalHud.gd")

var objectives := preload("res://gameplay/RelayObjectives.gd").new()
var round_state
var night := false

func has_red_sky() -> bool:
	var killer = hunter if is_instance_valid(hunter) else player
	return is_instance_valid(killer) and killer.has_method("finale_active") and killer.finale_active()

var profile := preload("res://characters/survivors/dummy.tres")
var player
var hunter
var allies: Array = []
var hunter_brain
var hunter_profile_index := -1
var survival_hud := SurvivalHud.new()
var remaining_targets := 0
var hud := preload("res://UI/Touch.gd").new()
const Terror := preload("res://audio/TerrorMusic.gd")
var terror := Terror.new()

func _ready():
	add_child(terror)
	add_child(objectives)
	var arena: Node3D = prepared_map if prepared_map else Arenas.MAPS[arena_index].new()
	add_child(arena)
	var killer := profile.has_meta("controller")
	if not mode and not custom:
		if not killer and hunter_profile_index not in Roster.KILLERS:
			hunter_profile_index = Roster.KILLERS.pick_random()
		var opponent = profile if killer else Roster.PROFILES[hunter_profile_index]
		objectives.install(arena,true,opponent.resource_name == "Noli",not killer)
	routes = ArenaRoutes.new(arena)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	layer.add_child(survival_hud)
	if killer:
		player = load(profile.get_meta("controller")).new()
		player.routes = routes
		for point in ([] if custom or mode else starts.survivors.slice(0,4)):
			spawn_survivor(point,routes,player,true)
	else:
		player = DefaultController.new()
	player.profile = profile
	player.show_reveals = killer
	player.controls = hud
	player.position = GlassHouse.HUNTER_SPAWN if killer else GlassHouse.SURVIVOR_SPAWN
	if not custom and mode != 3:
		player.position = starts.killers[0] if killer else starts.survivors[0]
	player.collision_layer = 2
	player.collision_mask = 3
	add_child(player)
	player.avatar.apply_skin(local_skin)
	if local_skin >= 3: player.meshes = player.avatar.find_children("*","MeshInstance3D",true,false)
	hud.turned.connect(player.look)
	if killer:
		survival_hud.show_remaining_targets(remaining_targets)
	else:
		start_survival(routes)
	if mode: setup_minigame(killer)
	add_child(preload("res://UI/DevOverlay.gd").new())
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float):
	if mode:
		if potato: potato.step(delta)
		if mode == 1:
			for bot in allies:
				if bot.alive:
					var first: float = bot.position.distance_squared_to(killers[0].position)
					bot.brain.threat = killers[0] if first < bot.position.distance_squared_to(killers[1].position) else killers[1]
		return
	if objectives.panel and is_instance_valid(hunter):
		objectives.update_player(delta)
		survival_hud.objective.text = objectives.caption()
		survival_hud.objective.visible = not objectives.panel.active

func _process(_delta: float):
	if mode == 3:
		View.show_local(player,survival_hud)
		return
	var music_killer = hunter if is_instance_valid(hunter) else player
	var survivors := get_tree().get_nodes_in_group("survivor_target")
	var target = Terror.music_survivor(player,music_killer,survivors)
	var distance := Terror.threat_distance(target,music_killer)
	var lms := Terror.last_survivor_theme(round_state,music_killer,survivors)
	var music_name := Terror.killer_name(music_killer) if round_state == null or not round_state.ended else ""
	terror.update_music(distance,Terror.chase_started(target,music_killer,distance),_delta,music_name,lms)
	if is_instance_valid(player):
		View.show_local(player,survival_hud)
		if round_state != null:
			var killer = hunter if is_instance_valid(hunter) else player
			survival_hud.banner.text = round_state.banner(killer.profile.resource_name)
			var opponents: Array = [hunter]+allies if is_instance_valid(hunter) else get_tree().get_nodes_in_group("survivor_target")
			if mode:
				survival_hud.banner.text = "DOUBLE TROUBLE" if mode == 1 else "ONE BOUNCE"
				survival_hud.objective.text = "%d Killers   •   %d Survivors" % [killers.size(),remaining_targets]
				if mode == 4:
					survival_hud.banner.text = "JUGGERNAUT"
					survival_hud.objective.text = "Killer HP %d / 2000   •   %d Survivors" % [killers[0].health.current,remaining_targets]
				if hunter: opponents = killers+allies
			View.local_marks(player,opponents,round_state.lms_reveal_left > 0)

func start_survival(routes: RefCounted):
	if not custom and not mode:
		spawn_hunter(hunter_profile_index,starts.killers[0])
		if round_state: objectives.bind_player(player,round_state,survival_hud)
	player.add_to_group("survivor_target")
	remaining_targets = 1
	for point in ([] if custom or mode else starts.survivors.slice(1,4)):
		allies.append(spawn_survivor(point,routes,hunter,false))
	survival_hud.show_health(player.health.current,player.health.maximum)
	player.health.changed.connect(func(): survival_hud.show_health(player.health.current,player.health.maximum))
	player.health.depleted.connect(on_target_eliminated.bind(player))

func spawn_hunter(chosen: int, point: Vector3):
	var killer_profile: Resource = Roster.PROFILES[chosen]
	hunter = load(killer_profile.get_meta("controller")).new()
	hunter.profile = killer_profile
	hunter.local_input = false
	hunter.controls = RemoteInput.new()
	hunter.position = point
	hunter.collision_layer = 2
	hunter.collision_mask = 3
	hunter.routes = routes
	add_child(hunter)
	hunter_brain = Hunter.new()
	hunter_brain.actor = hunter
	hunter_brain.routes = routes
	hunter_brain.survivor = player
	add_child(hunter_brain)

func spawn_survivor(point: Vector3, routes: RefCounted, threat: Node3D, show_reveals: bool, role := -1) -> CharacterBody3D:
	var survivor := TrainingSurvivor.new()
	if role in Roster.SURVIVORS:
		survivor.profile = Roster.PROFILES[role]
	survivor.position = point
	survivor.brain.routes = routes
	survivor.brain.threat = threat
	survivor.show_reveals = show_reveals
	survivor.brain.rng.seed = 3107+remaining_targets*17
	survivor.brain.replan_left = .5+remaining_targets*.25
	add_child(survivor)
	remaining_targets += 1
	survivor.health.depleted.connect(on_target_eliminated.bind(survivor))
	return survivor

func on_target_eliminated(survivor):
	var death := preload("res://gameplay/SurvivorRagdoll.gd")
	if not custom or can_process():
		death.spawn(self,survivor.profile,survivor.avatar.global_transform)
	if survivor == player:
		survivor.eliminate()
		death.red_screen(get_viewport())
	var killer = hunter if is_instance_valid(hunter) else player
	if killer == player and survivor.health.killed_by_killer:
		player.points_earned.emit(25)
	if killer.has_method("record_death"):
		killer.record_death(survivor.position)
	if custom and survivor != player:
		allies.erase(survivor)
		survivor.queue_free()
	if mode == 4 and not player.alive and player.pivot.get_parent() == survivor:
		# Follow a surviving teammate while the team can still win.
		hud.hide()
		for ally in allies:
			if ally.alive and ally.health.current > 0:
				player.pivot.reparent(ally,false)
				player.pivot.position = Vector3.UP*1.56
				player.boom.add_excluded_object(ally.get_rid())
				break
	remaining_targets -= 1
	survivor_eliminated.emit(survivor == player)
	if killer == player:
		survival_hud.show_remaining_targets(remaining_targets)
		if not custom and remaining_targets == 0:
			practice_cleared.emit()

func setup_minigame(as_killer: bool):
	if mode == 4:
		if not as_killer:
			spawn_hunter(Roster.KILLERS.pick_random(),starts.killers[0])
			hud.juggernaut_m1 = true
			player.juggernaut = true
		var boss = player if as_killer else hunter
		killers.append(boss)
		boss.condition.stun_duration_multiplier = .5
		boss.minimum_attack_cooldown = 2.0
		boss.health.maximum = 2000
		boss.health.current = 2000
		boss.health.changed.emit()
		boss.health.depleted.connect(round_state.finish)
		while remaining_targets < 8:
			var ally = spawn_survivor(starts.survivors[remaining_targets],routes,boss,as_killer)
			ally.juggernaut = true
			ally.brain.replan_left = 0
			allies.append(ally)
		if as_killer: survival_hud.show_remaining_targets(remaining_targets)
		return
	if mode == 3:
		potato = preload("res://gameplay/HotPotato.gd").new()
		add_child(potato)
		potato.setup()
		return
	if mode == 2:
		player.health.maximum = 555
		player.health.current = 555
		player.health.changed.emit()
	if as_killer: killers.append(player)
	var roles := Roster.KILLERS.duplicate()
	roles.shuffle()
	while killers.size() < (2 if mode == 1 else 8):
		var i := killers.size()
		spawn_hunter(roles[i%roles.size()],starts.killers[i])
		killers.append(hunter)
	if as_killer: hunter = null
	if mode == 1:
		while remaining_targets < 8:
			var bot = spawn_survivor(starts.survivors[remaining_targets],routes,killers[remaining_targets%2],as_killer)
			allies.append(bot)
		if as_killer: survival_hud.show_remaining_targets(remaining_targets)
