extends RefCounted

var stick := Vector2.ZERO
var low := false
var fast := false
var cast := false
var ghostcast := false
var colacast := false
var fourthcast := false
var fourth_cooldown := 0
var cola_cooldown := 0
var shiftlock := false
var can_crouch := true
var cooldown := -1
var ghost_cooldown := -1
var killer_requests: Array[int] = []

func configure_killer(_labels: PackedStringArray):
	can_crouch = false

func take_killer_requests() -> Array[int]:
	var requests := killer_requests
	killer_requests = []
	return requests

func show_cooldowns(_timers: PackedFloat32Array):
	pass

func configure_survivor(_labels: PackedStringArray):
	pass
