extends Node

signal changed
signal depleted

var maximum := 100
var current := 100
var burn_ticks := 0
var burn_amount := 0
var until_tick := 0.0

func damage(amount: int):
	if amount <= 0 or current == 0:
		return
	current = maxi(current-amount,0)
	if current == 0:
		burn_ticks = 0
		depleted.emit()
	changed.emit()

func ignite(seconds: int, amount_per_second: int):
	if current == 0:
		return
	if burn_ticks == 0:
		until_tick = 1.0
	burn_ticks = seconds
	burn_amount = amount_per_second
	changed.emit()

func _physics_process(delta: float):
	if burn_ticks <= 0:
		return
	until_tick -= delta
	while burn_ticks > 0 and until_tick <= .00001:
		until_tick += 1.0
		burn_ticks -= 1
		damage(burn_amount)

func heal(amount: int):
	if current > 0 and amount > 0:
		current = mini(maximum,current+amount)
		changed.emit()
