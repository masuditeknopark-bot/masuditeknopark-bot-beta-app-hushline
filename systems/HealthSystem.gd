extends Node

signal changed
signal depleted
signal damaged(amount: int)

var invulnerable_left := 0.0
var maximum := 100
var current := 100
var burn_ticks := 0
var burn_amount := 0
var until_tick := 0.0
var protection_left := 0.0
var weakness_left := 0.0
var bleed_ticks := 0
var next_bleed := 0.0
var killed_by_killer := false

func damage(amount: int, from_killer := false):
	if amount <= 0 or current == 0 or invulnerable_left > 0:
		return
	if protection_left > .00001:
		amount = ceili(amount*.5)
	if weakness_left > .00001:
		amount = ceili(amount*1.5)
	damaged.emit(mini(amount,current))
	if amount >= current:
		killed_by_killer = from_killer
		kill()
	else:
		current -= amount
		changed.emit()

func kill():
	if current <= 0:
		return
	current = 0
	burn_ticks = 0
	bleed_ticks = 0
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

func bleed(seconds: int):
	if current > 0:
		bleed_ticks = seconds
		next_bleed = 1.0

func _physics_process(delta: float):
	invulnerable_left = maxf(0.0,invulnerable_left-delta)
	protection_left = maxf(0.0,protection_left-delta)
	weakness_left = maxf(0.0,weakness_left-delta)
	if bleed_ticks > 0:
		next_bleed -= delta
		while bleed_ticks > 0 and next_bleed <= .00001:
			next_bleed += 1.0
			bleed_ticks -= 1
			damage(2)
	if burn_ticks > 0:
		until_tick -= delta
		while burn_ticks > 0 and until_tick <= .00001:
			until_tick += 1.0
			burn_ticks -= 1
			damage(burn_amount,true)

func heal(amount: int):
	if current > 0 and amount > 0:
		current = mini(maximum,current+amount)
		changed.emit()
