extends Node3D

signal survivor_eliminated(is_local: bool)
signal practice_cleared

const GlassHouse := preload("res://maps/GlassHouse.gd")
const DefaultController := preload("res://gameplay/PlayerController.gd")
const TrainingSurvivor := preload("res://gameplay/TrainingSurvivor.gd")
const ArenaRoutes := preload("res://maps/ArenaRoutes.gd")
const Hunter := preload("res://gameplay/Hunter.gd")
const SurvivalHud := preload("res://UI/SurvivalHud.gd")
const Health := preload("res://systems/HealthSystem.gd")

var profile := preload("res://characters/survivors/dummy.tres")
var player
var hunter: CharacterBody3D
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
		spawn_survivor(GlassHouse.PRACTICE_TARGETS[0])
		spawn_survivor(GlassHouse.PRACTICE_TARGETS[1],[Vector3(-6,0,4),Vector3(-14,0,4)])
		spawn_survivor(GlassHouse.PRACTICE_TARGETS[2],[Vector3(-10,0,-2),Vector3(-10,0,-8)])
		spawn_survivor(GlassHouse.PRACTICE_TARGETS[3],[Vector3(17,2.1,3),Vector3(17,2.1,11)])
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

func start_survival(routes: RefCounted):
	player.health = Health.new()
	player.add_child(player.health)
	hunter = Hunter.new()
	hunter.survivor = player
	hunter.position = GlassHouse.HUNTER_SPAWN
	hunter.routes = routes
	add_child(hunter)
	survival_hud.show_health(player.health.current,player.health.maximum)
	player.health.changed.connect(func(): survival_hud.show_health(player.health.current,player.health.maximum))
	player.health.depleted.connect(func(): survivor_eliminated.emit(true))

func spawn_survivor(point: Vector3, stops: Array = []):
	var survivor := TrainingSurvivor.new()
	survivor.position = point
	survivor.patrol = PackedVector3Array(stops)
	add_child(survivor)
	remaining_targets += 1
	survivor.health.depleted.connect(on_target_eliminated)

func on_target_eliminated():
	remaining_targets -= 1
	survivor_eliminated.emit(false)
	survival_hud.show_remaining_targets(remaining_targets)
	if remaining_targets == 0:
		practice_cleared.emit()
