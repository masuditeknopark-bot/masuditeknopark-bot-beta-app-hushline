extends "res://tests/phase1.gd"

func advance(count: int):
	for i in count:
		await physics_frame

func run():
	var stage := preload("res://multiplayer/NetworkMatch.gd").new()
	stage.authoritative = true
	stage.local_peer = 0
	stage.roles = {1:1,2:8,3:0,4:3,5:4,6:0,7:0}
	root.add_child(stage)
	var floor_set := preload("res://scripts/Set.gd").new()
	stage.add_child(floor_set)
	floor_set.block(Vector3(0,499.5,0),Vector3(40,1,40),"404040")
	var op = stage.fighters[2]
	var kit = op.ability
	var ally = stage.fighters[3]
	var killer = stage.fighters[1]
	var origin := Vector3(0,500,0)
	for id in stage.fighters:
		stage.fighters[id].position = origin+Vector3(id+3,0,0)
	op.position = origin
	await advance(5)
	check(op.health.current==115 and op.stamina.maximum==90,"007n7 stats")
	kit.request(op,1)
	kit.request(op,0)
	check(kit.tags.is_empty() and kit.timers[1]==0,"No remote tag or empty teleport")
	for id in range(3,8):
		stage.fighters[id].position = origin+Vector3(1,0,1)
		kit.request(op,0)
		stage.fighters[id].position = origin+Vector3(id*2,0,-6)
	check(kit.tags.size()==4 and not stage.fighters[7] in kit.tags,"Four unique tags")
	check(stage.snapshot_for(2)[0][2][7] and not stage.snapshot_for(7)[0][2][7],"Private highlight")
	killer.position = ally.position+Vector3(0,0,2)
	kit.request(op,2)
	await advance(4)
	check(not killer.condition.is_stunned(),"Shockwave windup")
	await advance(4)
	check(killer.condition.is_stunned() and stage.snapshot_for(1)[28]>.9 and stage.snapshot_for(3)[28]>.9,"Stun and flash replicated")
	await advance(60)
	check(killer.condition.flash_left==0 and killer.condition.is_stunned(),"Flash expires before stun")
	kit.request(op,1)
	await advance(8)
	for target in kit.tags:
		check(target.position.distance_to(op.position)<1.6,"Tagged ally teleported")
	ally.health.damage(20)
	kit.request(op,3)
	await advance(301)
	check(ally.health.current==90 and kit.timers[3]>19,"Heal II and cooldown")
	stage.queue_free()
	await process_frame
	quit(failures)
