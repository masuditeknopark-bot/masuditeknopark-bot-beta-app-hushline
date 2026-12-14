extends Node3D

signal survivor_eliminated(is_local: bool)
signal practice_cleared

const GlassHouse := preload("res://maps/GlassHouse.gd")
const DefaultController := preload("res://gameplay/PlayerController.gd")
const TrainingSurvivor := preload("res://gameplay/TrainingSurvivor.gd")
const ArenaRoutes := preload("res://maps/ArenaRoutes.gd")
const Hunter := preload("res://gameplay/KillerBrain.gd")
const Roster := preload("res://characters/Roster.gd")
const RemoteInput := preload("res://multiplayer/RemoteInput.gd")
const SurvivalHud := preload("res://UI/SurvivalHud.gd")

var profile := preload("res://characters/survivors/dummy.tres")
var player
var hunter
var hunter_brain
var hunter_profile_index := -1
var survival_hud := SurvivalHud.new()
var remaining_targets := 0
var hud := preload("res://UI/Touch.gd").new()

func _ready():
	var arena := GlassHouse.new()
	add_child(arena)
	var routes := ArenaRoutes.new(arena)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	layer.add_child(survival_hud)
	var killer := profile.has_meta("controller")
	if killer:
		player = load(profile.get_meta("controller")).new()
		player.routes = routes
		for point in GlassHouse.PRACTICE_TARGETS:
			spawn_survivor(point,routes)
	else:
		player = DefaultController.new()
	player.profile = profile
	player.controls = hud
	player.position = GlassHouse.SURVIVOR_SPAWN
	player.collision_layer = 2
	player.collision_mask = 3
	add_child(player)
	hud.turned.connect(player.look)
	if killer:
		survival_hud.show_remaining_targets(remaining_targets)
	else:
		start_survival(routes)
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(_delta: float):
	if is_instance_valid(player):
		survival_hud.show_status(player.condition.slow_left>0,player.condition.is_invisible(),player.health.burn_ticks>0,player.condition.is_stunned())
		survival_hud.show_stamina(player.stamina.current,player.ability!=null and player.ability.boost_left>0)

func start_survival(routes: RefCounted):
	var chosen := hunter_profile_index if hunter_profile_index in [1,2] else randi_range(1,2)
	var killer_profile: Resource = Roster.PROFILES[chosen]
	hunter = load(killer_profile.get_meta("controller")).new()
	hunter.profile = killer_profile
	hunter.local_input = false
	hunter.controls = RemoteInput.new()
	hunter.position = GlassHouse.HUNTER_SPAWN
	hunter.collision_layer = 2
	hunter.collision_mask = 3
	hunter.routes = routes
	add_child(hunter)
	player.add_to_group("survivor_target")
	hunter_brain = Hunter.new()
	hunter_brain.actor = hunter
	hunter_brain.routes = routes
	hunter_brain.survivor = player
	add_child(hunter_brain)
	survival_hud.show_health(player.health.current,player.health.maximum)
	player.health.changed.connect(func(): survival_hud.show_health(player.health.current,player.health.maximum))
	player.health.depleted.connect(func(): survivor_eliminated.emit(true))

func spawn_survivor(point: Vector3, routes: RefCounted):
	var survivor := TrainingSurvivor.new()
	survivor.position = point
	survivor.brain.routes = routes
	survivor.brain.threat = player
	survivor.brain.rng.seed = 3107+remaining_targets*17
	survivor.brain.replan_left = .5+remaining_targets*.25
	add_child(survivor)
	remaining_targets += 1
	survivor.health.depleted.connect(on_target_eliminated)

func on_target_eliminated():
	remaining_targets -= 1
	survivor_eliminated.emit(false)
	survival_hud.show_remaining_targets(remaining_targets)
	if remaining_targets == 0:
		practice_cleared.emit()
