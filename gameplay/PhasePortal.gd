extends Node3D

const Visuals := preload("res://scripts/EffectVisuals.gd")


func _ready():
	add_to_group("network_effect")
	set_meta("effect","portal")
	add_child(Visuals.build(&"portal"))
