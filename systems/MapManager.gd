extends Node3D

signal survivor_eliminated(is_local: bool)
signal practice_cleared

const View := preload("res://systems/FighterView.gd")
const Arenas := preload("res://maps/Arenas.gd")
var custom := false
var routes: RefCounted
var prepared_map: Node3D
var arena_index := 0
var local_skin := 0
const GlassHouse := preload("res://maps/GlassHouse.gd")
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
	routes = ArenaRoutes.new(arena)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	layer.add_child(survival_hud)
	var killer := profile.has_meta("controller")
	if killer:
		player = load(profile.get_meta("controller")).new()
		player.routes = routes
		for point in ([] if custom else GlassHouse.MULTIPLAYER_SPAWNS):
			spawn_survivor(point,routes,player,true)
	else:
		player = DefaultController.new()
	player.profile = profile
	player.show_reveals = killer
	player.controls = hud
	player.position = GlassHouse.HUNTER_SPAWN if killer else GlassHouse.SURVIVOR_SPAWN
	player.collision_layer = 2
	player.collision_mask = 3
	add_child(player)
	player.avatar.apply_skin(local_skin)
	if local_skin == 3: player.meshes = player.avatar.find_children("*","MeshInstance3D",true,false)
	hud.turned.connect(player.look)
	if killer:
		survival_hud.show_remaining_targets(remaining_targets)
	else:
		start_survival(routes)
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float):
	if not custom and is_instance_valid(hunter):
		objectives.step(delta,[player],round_state)
		survival_hud.objective.text = objectives.caption()

func _process(_delta: float):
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
			night = arena_index == 1 and round_state.elapsed >= 90.0
			survival_hud.banner.text = round_state.banner(killer.profile.resource_name)
			var opponents: Array = [hunter]+allies if is_instance_valid(hunter) else get_tree().get_nodes_in_group("survivor_target")
			View.local_marks(player,opponents,round_state.lms_reveal_left > 0)

func start_survival(routes: RefCounted):
	if not custom:
		var chosen := hunter_profile_index if hunter_profile_index in Roster.KILLERS else int(Roster.KILLERS.pick_random())
		spawn_hunter(chosen,GlassHouse.HUNTER_SPAWN)
	player.add_to_group("survivor_target")
	remaining_targets = 1
	for point in ([] if custom else GlassHouse.SOLO_ALLY_SPAWNS):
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
	remaining_targets -= 1
	survivor_eliminated.emit(survivor == player)
	if killer == player:
		survival_hud.show_remaining_targets(remaining_targets)
		if not custom and remaining_targets == 0:
			practice_cleared.emit()
