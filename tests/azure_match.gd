extends SceneTree

const Match := preload("res://multiplayer/NetworkMatch.gd")
var failures := 0

func _initialize():
	run.call_deferred()

func check(value: bool, message: String):
	if value:
		print("PASS ",message)
	else:
		push_error(message)
		failures += 1

func frames(count: int):
	for i in count:
		await physics_frame

func run():
	var server := Match.new()
	server.authoritative = true
	server.roles = {1:5,2:0}
	server.local_peer = 0
	root.add_child(server)
	var azure = server.fighters[1]
	check(azure.avatar.textured_tentacles and azure.avatar.tentacles.size()==4
		and azure.avatar.tentacles[0].rotation.y>0 and azure.avatar.tentacles[3].rotation.y<0
		and not azure.avatar.imported_tentacles.visible,"Azure fans four separate textured tentacles out from the body at idle")
	var idle_fan: float = absf(azure.avatar.tentacles[0].rotation.y)
	azure.avatar.animate(azure.avatar.walk_speed,.25)
	check(azure.avatar.run_blend==0.0 and absf(azure.avatar.model_limbs[0].rotation.z)>.2
		and absf(azure.avatar.tentacles[0].rotation.y)>1.05,"Azure walks with alternating steps and tentacles spread")
	azure.avatar.animate(6.6,.25)
	check(azure.avatar.model_limbs.size()==4 and absf(azure.avatar.model_limbs[0].rotation.z)>.1
		and absf(azure.avatar.tentacles[0].rotation.y)<idle_fan,"Azure moves the imported limbs and folds tentacles back while running")
	azure.avatar.reaching = true
	azure.avatar.animate(0.0,.3)
	check(absf(azure.avatar.tentacles[0].rotation.y)>2.7 and azure.avatar.tentacles[0].scale.z>1.1,
		"Enstrangle brings the textured tentacles forward and extends them")
	var survivor = server.fighters[2]
	for actor in server.fighters.values():
		if "ai_enabled" in actor:
			actor.ai_enabled = false
			actor.position = Vector3(-60,.05,0)
	azure.position = Vector3(57,.05,12)
	survivor.position = Vector3(57,.05,10.1)
	await frames(12)
	server.queue_ability(1,0,PI)
	await frames(110)
	check(is_zero_approx(azure.oblation),"missed M1 grants no Oblation")
	survivor.condition.add_atropa(3)
	server.queue_ability(1,0,0.0)
	await frames(27)
	check(survivor.health.current==75 and azure.oblation==.5 and survivor.condition.atropa.is_empty(),"Perforating uses Atropa for damage and awards half an Oblation")
	survivor.position = Vector3(57,.05,-36)
	server.queue_ability(1,1,0.0)
	await frames(56)
	check(azure.bulbs.size()==1 and survivor.condition.atropa.is_empty(),"bulb cannot detect outside 20.25 m")
	survivor.position = Vector3(57,.05,-9)
	await frames(4)
	check(survivor.condition.atropa.size()>=1 and is_equal_approx(azure.oblation,.7),"authoritative bulb detects and fires 19.5 m away")
	azure.bulbs[0].set_physics_process(false)
	survivor.position = Vector3(57,.05,-27)
	server.queue_ability(1,2,0.0)
	await frames(150)
	check(azure.vines.size()==1 and azure.vines[0].victim==null,"vine cannot detect outside 36 m")
	survivor.position = Vector3(57,.05,-25)
	await frames(40)
	check(azure.vines[0].trapped==survivor and is_equal_approx(azure.oblation,1.7),"Stigmatize both detects and roots at 35.5 m")
	survivor.health.damage(11)
	check(azure.vines[0].trapped==null and survivor.condition.haste_left>0,"damage breaks the vine and grants haste")
	azure.bulbs[0].set_physics_process(false)
	survivor.health.heal(100)
	azure.position = Vector3(57,.05,53)
	survivor.position = Vector3(57,.05,-50)
	await frames(5)
	server.queue_ability(1,3,0.0)
	await frames(40)
	check(azure.grab_left<=0 and survivor.health.current==100,"Enstrangle rejects distant targets")
	survivor.position = Vector3(57,.05,38)
	azure.timers[3] = 0
	server.queue_ability(1,3,0.0)
	await frames(40)
	check(azure.grab_left>4.8 and azure.timers[3]>19 and azure.health.invulnerable_left>.5 and survivor.position.distance_to(azure.position)<3.0,"Enstrangle pulls from 15 m, holds for 5 seconds and starts 20-second cooldown")
	check(server.snapshot_for(1)[18][0]=="LEMPAR" and survivor.condition.is_stunned(),"the server advertises Throw and immobilizes the survivor")
	await frames(65)
	check(azure.can_throw() and survivor.health.current==100,"Enstrangle waits for M1 instead of throwing automatically")
	azure.timers[0] = 1.0
	server.queue_ability(1,0,0.0)
	var before_throw: Vector3 = survivor.position
	await frames(5)
	check(survivor.position.z<before_throw.z-2 and survivor.health.current==80 and is_equal_approx(azure.oblation,2.2),"M1 throws for 20 damage and awards half an Oblation")
	azure.timers[3] = 0
	server.queue_ability(1,3,0.0)
	await frames(340)
	check(not azure.can_throw() and not survivor.condition.grabbed and survivor.health.current==80,"hold timeout releases without applying throw damage")
	var defeated = server.fighters[-1]
	survivor.position = Vector3(-55,.05,30)
	defeated.position = azure.position+Vector3(0,0,-2)
	defeated.health.current = 1
	await frames(3)
	server.queue_ability(1,0,0.0)
	await frames(31)
	check(defeated.health.current==0 and is_equal_approx(azure.oblation,7.7),"an Azure M1 elimination grants five Oblation in addition to the cast reward")
	azure.oblation = 15
	server.queue_ability(1,4,0.0)
	await frames(295)
	check(azure.golem and azure.oblation==0 and azure.stamina.maximum==50,"summon consumes Oblation and enables Golem stamina")
	check(not azure.condition.stun(3.0) and not azure.condition.is_stunned(),"Golem rejects stun for its entire form")
	var client := Match.new()
	client.roles = server.roles.duplicate()
	client.local_peer = 1
	root.add_child(client)
	client.apply_snapshot(server.snapshot_for(1),server.world_effects())
	check(client.replicas[1].golem and client.hud.killer_labels[1]=="BLOOMING" and client.stats.energy.max_value==50,"client applies Golem model, skill labels and stamina")
	check(client.effects.size()>=3,"client receives plants and parked body")
	# Move both bodies away from plants to observe Golem damage in isolation.
	azure.position = Vector3(0,.05,24)
	survivor.position = Vector3(0,.05,22)
	survivor.health.heal(100)
	survivor.condition.consume_atropa()
	survivor.condition.add_atropa(2)
	await frames(4)
	server.queue_ability(1,0,0.0)
	await frames(3)
	check(survivor.health.current==72 and survivor.condition.atropa.size()==2,"Pummeling adds damage without consuming Atropa")
	server.queue_ability(1,1,0.0)
	await frames(46)
	check(survivor.health.current<72 and survivor.condition.is_stunned(),"Blooming damages and knocks down nearby survivors")
	await frames(470)
	server.queue_ability(1,2,0.0)
	await frames(4)
	check(survivor.condition.pending_slow>0 and azure.fissures.size()==1,"Unearthing hits and leaves a slowing fissure")
	await frames(153)
	server.queue_ability(1,3,0.0)
	await frames(4)
	var paused: float = azure.golem_time
	await frames(12)
	check(not azure.golem and is_equal_approx(azure.golem_time,paused),"parked Golem pauses its lifetime")
	client.apply_snapshot(server.snapshot_for(1),server.world_effects())
	check(not client.replicas[1].golem and client.hud.killer_labels[0]=="PERFORATING","client restores Azure state after Burrowing")
	quit(failures)
