extends Node3D

const Visuals := preload("res://scripts/EffectVisuals.gd")
var lifetime: float

func _ready():
	add_to_group("network_effect")
	set_meta("effect","portal")
	add_child(Visuals.build(&"portal"))

func _physics_process(delta: float):
	lifetime -= delta
	if lifetime <= .00001:
		queue_free()
