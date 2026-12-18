extends "res://tests/phase1.gd"

const Fighter := preload("res://gameplay/PlayerController.gd")
const Controls := preload("res://multiplayer/RemoteInput.gd")
const View := preload("res://systems/FighterView.gd")
var arena := preload("res://scripts/Set.gd").new()
var medic
var ally
var soldier
var hunter

func advance(frames: int):
	for i in frames:
		await physics_frame

func spawn(profile: Resource, at: Vector3):
	var player := Fighter.new()
	player.local_input = false
	player.controls = Controls.new()
	player.profile = profile
	player.collision_layer = 2
	player.position = at
	player.show_reveals = false
	arena.add_child(player)
	player.add_to_group("killer_target" if profile.has_meta("controller") else "survivor_target")
	return player

func run():
	root.add_child(arena)
	arena.block(Vector3(0,-.5,0),Vector3(240,1,240),"404040")
	medic = spawn(preload("res://characters/survivors/caretaker.tres"),Vector3.ZERO)
	ally = spawn(preload("res://characters/survivors/dummy.tres"),Vector3(1,0,-4))
	soldier = spawn(preload("res://characters/survivors/swordmaster.tres"),Vector3(10,0,-4))
	hunter = spawn(preload("res://characters/killers/bara.tres"),Vector3(0,0,3))
	await advance(4)
	await caretaker_skills()
	await soldier_skills()
	await pray()
	quit(failures)

func effect_count(kind: String) -> int:
	return get_nodes_in_group("network_effect").filter(func(node): return node.get_meta("effect")==kind).size()

func caretaker_skills():
	check(medic.health.current==90 and medic.health.maximum==90 and medic.stamina.current==130,
		"Caretaker has 90 HP and 130 stamina")
	medic.stamina.current = 140
	medic.health.damage(35)
	ally.health.damage(40)
	soldier.health.damage(40)
	hunter.health.damage(20)
	medic.controls.cast = true
	await advance(120)
	check(medic.stamina.current==130 and medic.ability.casting==0 and effect_count("elixir")==0,
		"stamina recovers to 130 while Medicated winds up")
	await advance(12)
	check(medic.ability.casting==-1 and effect_count("elixir")==1
		and medic.ability.timers[0]>15.25,"Medicated throws after 2.1 seconds and has 17.5 second cooldown")
	await advance(42)
	check(effect_count("medicated")==1 and medic.health.current==60 and ally.health.current==65,
		"thrown potion spawns a dome healing several survivors for 5 HP")
	await advance(302)
	check(medic.health.current==80 and ally.health.current==85 and effect_count("medicated")==0,
		"five healing pulses then dome expires")
	check(hunter.health.current==80 and soldier.health.current==60,
		"Medicated excludes killer and distant allies")
	medic.ability.request(medic,1)
	check(medic.ability.monitor_left==0 and is_equal_approx(medic.ability.windup_left,.002),
		"Monitor has 2 ms windup")
	await advance(2)
	var actors := [medic,ally,soldier,hunter]
	var highlighted := View.marked(medic,actors)
	check(highlighted.size()==3 and highlighted.has(hunter) and highlighted.has(ally)
		and View.marked(hunter,actors).is_empty() and View.marked(ally,actors).is_empty()
		and medic.ability.timers[1]>7.45,"Monitor privately highlights killer and allies with 7.5 s cooldown")
	ally.ability.request(ally,3)
	var heard := View.marked(ally,actors)
	check(heard.size()==1 and heard.has(medic),"Hear selects only the nearest character")
	ally.ability.request(ally,1)
	ally.ability.request(ally,3)
	check(not ally.ability.hearing and ally.ability.casting==1,"Hear may be cancelled during Ghostburger windup")
	ally.condition.stun(.5)
	await advance(180)
	check(View.marked(medic,actors).is_empty() and medic.ability.monitor_left<=.00001,"Monitor expires after 3 seconds")
	check(ally.ability.casting==-1 and not ally.condition.is_invisible(),"stun cancels a pending cast")
	medic.controls.colacast = true
	await advance(62)
	check(not hunter.condition.is_stunned() and medic.ability.casting==2,
		"Slice windup has no early hit")
	await advance(7)
	check(hunter.condition.stun_left>3.0 and hunter.condition.blind_left>5.90
		and medic.ability.timers[2]>18.8 and effect_count("slice")==1,
		"Slice stuns a killer behind Caretaker for 3.1 s with 6 s blindness and 20 s cooldown")
	await advance(190)
	check(not hunter.condition.is_stunned() and hunter.condition.blind_left>2.7,
		"Slice blindness outlasts stun")
	await advance(175)
	check(hunter.condition.blind_left==0,"Slice blindness clears")
	hunter.position = medic.position+Vector3(0,0,4.1)
	medic.ability.timers[2] = 0
	medic.controls.colacast = true
	await advance(70)
	check(not hunter.condition.is_stunned(),"4.1m is outside the reduced Slice radius")

func soldier_skills():
	await advance(ceili(hunter.condition.stun_immunity_left*60)+2)
	soldier.position = Vector3(25,0,0)
	hunter.position = Vector3(25,0,-2)
	soldier.controls.cast = true
	await advance(58)
	check(soldier.ability.casting==0 and not hunter.condition.is_stunned(),"Stab winds up 0.9999 seconds")
	await advance(7)
	check(hunter.condition.stun_left>2.9 and hunter.condition.stun_left<=2.99
		and soldier.ability.timers[0]>28.9,"Stab has 30 s cooldown and 2.99 s stun")
	await advance(182)
	check(not hunter.condition.is_stunned() and hunter.condition.slow_left>2.8
		and is_equal_approx(hunter.condition.speed_factor(),.1),"Stab applies 1/10 speed for three seconds after stun")
	await advance(181)
	check(hunter.condition.speed_factor()==1.0,"Stab slow expires")
	soldier.ability.timers[0] = 0
	soldier.position = Vector3(25,0,0)
	soldier.controls.cast = true
	hunter.position = Vector3(25,0,2)
	await advance(69)
	check(is_equal_approx(soldier.position.z,-5.0) and soldier.condition.slow_left>1.9 and soldier.condition.speed_factor()==.5,
		"missed Stab dashes exactly 5 m then halves speed for two seconds")
	await advance(121)
	soldier.position = Vector3(25,0,0)
	hunter.position = Vector3(25,0,-2)
	soldier.controls.ghostcast = true
	await advance(63)
	check(hunter.condition.stun_left>3.9 and hunter.condition.blind_left>3.91
		and soldier.ability.timers[1]>28.9,"Behead winds up 1 s then applies stun 4 s and blindness 4.01 s")
	for pair in [[5,6],[10,4],[15,2],[83,2]]:
		await advance(ceili((hunter.condition.stun_left+6.7)*60)+2)
		hunter.position = Vector3(25,0,-pair[0])
		soldier.ability.timers[2] = 0
		soldier.controls.colacast = true
		await advance(58)
		check(not hunter.condition.is_stunned() and soldier.ability.casting==2,"Shot! waits 1 s at %d m"%pair[0])
		await advance(5)
		check(absf(hunter.condition.stun_left-pair[1])<.09 and soldier.ability.timers[2]>50.9,
			"Shot! at %d m stuns %d s with 55 s cooldown"%pair)
	arena.block(Vector3(25,2,-10),Vector3(4,5,1),"505050")
	await advance(ceili((hunter.condition.stun_left+6.7)*60)+2)
	soldier.ability.timers[2] = 0
	soldier.controls.colacast = true
	await advance(304)
	check(not hunter.condition.is_stunned(),"Shot! respects cover")

func pray():
	var powers = soldier.ability
	powers.rng.seed = 103
	soldier.controls.fourthcast = true
	await advance(118)
	check(powers.casting==3 and powers.status_text=="","Pray takes two seconds")
	await advance(5)
	check(powers.status_text in powers.PRAY_RESULTS and powers.timers[3]>37.9,
		"Pray applies a random outcome and starts a 40 s cooldown")
	await advance(610)
	check(powers.status_text=="" and powers.PRAY_ROLLS==1_000_000,
		"Pray status expires and death chance is one roll in one million")
	soldier.health.current = 50
	powers.apply_prayer(soldier,"Heal")
	check(soldier.health.current==80,"Heal restores 30 HP")
	powers.apply_prayer(soldier,"Protection")
	soldier.health.damage(20)
	check(soldier.health.current==70,"Protection halves incoming damage")
	soldier.health.protection_left = 0
	powers.apply_prayer(soldier,"Weakness")
	soldier.health.damage(20)
	check(soldier.health.current==40,"Weakness increases incoming damage by half")
	soldier.health.weakness_left = 0
	powers.apply_prayer(soldier,"Speed")
	check(soldier.condition.speed_factor()==1.5,"Speed increases movement by half")
	soldier.condition.haste_left = 0
	powers.apply_prayer(soldier,"Slowness")
	check(soldier.condition.speed_factor()==.5,"Slowness halves speed")
	powers.apply_prayer(soldier,"Highlight")
	check(View.marked(hunter,[soldier,hunter]).has(soldier),"Highlight reveals Soldier to killer")
	powers.apply_prayer(soldier,"Bleeding")
	powers.timers[0] = 0
	powers.apply_prayer(soldier,"Ice Strike")
	hunter.position = Vector3(25,0,-2)
	soldier.controls.cast = true
	await advance(65)
	check(hunter.condition.stun_left>3.9,"Ice Strike extends stun by one second")
	check(soldier.health.current==38,"Bleeding drains 2 HP per second")
	powers.apply_prayer(soldier,"Death")
	soldier.health.heal(10)
	check(soldier.health.current==0,"death cannot be reversed by healing")
