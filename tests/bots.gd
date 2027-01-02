extends "res://tests/phase1.gd"

const GlassHouse := preload("res://maps/NewGlassHouses.gd")
const Routes := preload("res://maps/ArenaRoutes.gd")
const Roster := preload("res://characters/Roster.gd")
const Bot := preload("res://gameplay/TrainingSurvivor.gd")
const Killer := preload("res://gameplay/KillerController.gd")
const RemoteInput := preload("res://multiplayer/RemoteInput.gd")
var stage := Node3D.new()
var killer := Killer.new()
var routes

func advance(frames: int):
	for i in frames:
		await physics_frame

func spawn(kit: int, location: Vector3):
	var bot := Bot.new()
	if kit >= 0:
		bot.profile = Roster.PROFILES[kit]
	bot.position = location
	bot.brain.routes = routes
	bot.brain.threat = killer
	bot.brain.rng.seed = 4411
	bot.brain.reaction_left = 0
	stage.add_child(bot)
	return bot

func run():
	root.add_child(stage)
	var map := GlassHouse.new()
	stage.add_child(map)
	routes = Routes.new(map)
	killer.local_input = false
	killer.controls = RemoteInput.new()
	killer.profile = Roster.PROFILES[1]
	killer.position = Vector3(0,.05,12)
	killer.collision_layer = 2
	killer.collision_mask = 1
	stage.add_child(killer)
	for i in 180:
		await physics_frame
		if not routes.route(killer.position,Vector3.ZERO).is_empty():
			break
	await test_noob()
	await test_soldier()
	await test_caretaker()
	await test_traffic()
	quit(failures)

func test_noob():
	var bot = spawn(0,Vector3(0,.05,9))
	await advance(4)
	check(get_nodes_in_group("survivor_decoy").size()==2,"Noob uses Trick to split a close pursuit")
	await advance(45)
	check(killer.position.distance_to(bot.position)>5 and bot.stamina.current<100,"Noob flees while consuming real sprint stamina")
	await advance(207)
	check(bot.condition.is_invisible() and not bot.badge.visible,"Noob times Ghostburger and hides its nameplate")
	bot.queue_free()
	killer.position = Vector3(0,0,30)
	await advance(2)

	bot = spawn(0,Vector3.ZERO)
	bot.stamina.current = 35
	await advance(196)
	check(bot.ability.boost_left>10,"Noob drinks Cola while the killer is far and stamina is low")
	# Check actual travel rather than displacement across a turn.
	var distance := 0.0
	for frame in 25:
		var start: Vector3 = bot.position
		await physics_frame
		distance += bot.position.distance_to(start)
	check(distance>2 and distance<=3.01,"Cola sprint follows navigation capped at 2x walk speed")
	bot.queue_free()
	await advance(2)

	# Face opposite sides of opaque cover, within Hear range.
	killer.position = Vector3(6,0,-5)
	bot = spawn(0,Vector3(6,0,-1))
	await advance(3)
	check(bot.ability.hearing,"Noob samples Hear when out of sight")
	await advance(15)
	check(not bot.ability.hearing and bot.brain.alert_left>0,"Noob releases Hear and remembers the nearby threat")
	bot.queue_free()
	await advance(2)

func test_soldier():
	killer.position = Vector3(0,0,12)
	for skill in 3:
		killer.condition.stun_left = 0
		killer.condition.blind_left = 0
		var bot = spawn(3,Vector3(0,.05,3 if skill==2 else 9.5))
		if skill==1:
			bot.ability.timers[0] = 10
		await advance(248 if skill==2 else 67)
		check(bot.ability.timers[skill]>15 and killer.condition.is_stunned(),"Soldier aims and lands "+bot.profile.get_meta("survivor_labels")[skill])
		bot.queue_free()
		await advance(2)
	var medic = spawn(3,Vector3(-42,.05,24))
	medic.health.damage(30)
	medic.ability.rng.seed = 444
	await advance(126)
	check(medic.ability.timers[3]>37 and not medic.ability.status_text.is_empty(),"Injured Soldier casts Pray away from combat")
	medic.queue_free()
	killer.condition.stun_left = 0
	await advance(2)

func test_caretaker():
	killer.condition.stun_immunity_left = 0
	var bot = spawn(4,Vector3(0,.05,8.25))
	check(bot.stamina.current==130 and bot.health.current==90,"Caretaker bot uses its own stats")
	await advance(74)
	check(killer.condition.is_stunned() and killer.condition.blind_left>5,"Caretaker stays in range for Slice")
	bot.queue_free()
	await advance(2)

	killer.position = Vector3(-42,0,24)
	var patient = spawn(3,Vector3(1,.05,7))
	patient.ai_enabled = false
	patient.health.damage(40)
	bot = spawn(4,Vector3(0,.05,12))
	await advance(183)
	check(patient.health.current>60 and bot.ability.timers[0]>14,"Caretaker throws Medicated toward an injured ally")
	check(bot.ability.monitor_left>0 and killer.reveal_left==0,"Caretaker uses private Monitor without revealing its target to everyone")
	patient.queue_free()
	bot.queue_free()
	await advance(2)

func test_traffic():
	seed(25249)
	killer.position = Vector3(0,0,10)
	# Include a corner, a narrow doorway and both raised decks.
	var points := [Vector3(-79.1,.05,-65),Vector3(-10,.05,-.5),Vector3(17,2.15,7),Vector3(48,2.15,32),
		Vector3(27,.05,-25),Vector3(7,.05,9),Vector3(-53,.05,6),Vector3(0,.05,14)]
	var bots := []
	var profiles := {}
	for point in points:
		var bot = spawn(-1,point)
		bot.brain.rng.seed += bots.size()*101
		bots.append(bot)
		profiles[bot.profile.resource_name] = true
	check(profiles.size()>1 and bots.all(func(bot): return not bot.local_input and bot.avatar != null and bot.ability != null),
		"Eight AI spawn with random playable survivor kits")
	# Force a stale route through the outer wall. Normal movement must recover.
	bots[0].brain.path = PackedVector3Array([Vector3(-86,0,-65)])
	bots[0].brain.replan_left = 9
	var worst_stall := 0
	var stationary := PackedInt32Array()
	stationary.resize(bots.size())
	for sample in 40:
		await advance(30)
		for i in bots.size():
			var now: Vector3 = bots[i].position
			stationary[i] = stationary[i]+1 if points[i].distance_to(now)<.3 else 0
			worst_stall = maxi(worst_stall,stationary[i])
			points[i] = now
	check(worst_stall<4,"Eight survivors keep moving without a two-second stall over twenty seconds")
	check(bots[0].position.distance_to(Vector3(-79.1,.05,-65))>2,"Corner recovery reroutes a physically blocked survivor")
	check(bots.all(func(bot): return absf(bot.position.x)<GlassHouse.SIZE.x*.5 and absf(bot.position.z)<GlassHouse.SIZE.y*.5 and bot.is_on_floor()),
		"All eight stay inside arena collision and on walkable ground")
