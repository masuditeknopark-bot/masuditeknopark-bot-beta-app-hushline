extends "res://tests/phase1.gd"

func advance(count: int):
	for i in count:
		await physics_frame

func run():
	var stage := preload("res://multiplayer/NetworkMatch.gd").new()
	stage.authoritative = true
	stage.local_peer = 0
	stage.roles = {1:1,2:9,3:4,4:0,5:3,6:8}
	root.add_child(stage)
	var floor_set := preload("res://scripts/Set.gd").new()
	stage.add_child(floor_set)
	floor_set.block(Vector3(0,499.5,0),Vector3(60,1,60),"353535")
	var d = stage.fighters[2]
	var kit = d.ability
	var ally = stage.fighters[3]
	var origin := Vector3(0,500,0)
	for id in stage.fighters:
		stage.fighters[id].position = origin+Vector3(id+10,0,0)
	d.position = origin
	ally.position = origin+Vector3.RIGHT*2
	await advance(6)
	check(d.health.current==90 and d.stamina.maximum==110,"Deivy stats")
	ally.health.damage(30)
	ally.ability.timers[0] = 15
	kit.request(d,0)
	await advance(61)
	check(ally.health.current==61 and ally.ability.timers[0]<13.85,"Lantern heals and accelerates")
	kit.timers[0] = 0
	kit.request(d,0)
	await advance(61)
	check(ally.health.current==63 and kit.lamps.size()==2,"Lantern stacks")
	d.health.damage(1)
	check(kit.lamps.size()==1,"Lose one per hit")
	ally.ability.request(ally,1)
	await advance(3)
	kit.request(d,2)
	await advance(3)
	check(kit.monitor_left>2 and kit.timers[2]>7 and kit.timers[2]<=7.5,"Copy Monitor and cooldown")
	kit.request(d,1)
	await advance(61)
	check(kit.torches.size()==1,"First Lighttorch")
	d.position = origin+Vector3.FORWARD*8
	kit.timers[1] = 0
	kit.request(d,1)
	await advance(63)
	check(kit.torches.size()==2 and d.position.distance_to(origin)>7,"Placement lock")
	d.position += Vector3.RIGHT*2
	await advance(3)
	d.position -= Vector3.RIGHT*2
	await advance(4)
	check(d.position.distance_to(origin)<.2 and kit.haste_left>4,"Reenter to teleport")
	kit.request(d,3)
	var body: Vector3 = d.position
	stage.set_motion(2,Vector2.RIGHT,true,false,0)
	await advance(10)
	check(d.position.distance_to(body)<.05 and stage.snapshot_for(2)[29].length()>1.5 and d.is_in_group("survivor_target"),"Flying leaves vulnerable body and syncs view")
	kit.request(d,3)
	check(not kit.spirit and kit.timers[3]>29,"Return while cooldown remains")
	kit.timers[3] = 0
	kit.request(d,3)
	d.health.kill()
	await advance(2)
	check(not d.alive and not kit.spirit and kit.lamps.is_empty() and kit.torches.is_empty(),"Death ends spirit")
	stage.queue_free()
	await process_frame
	quit(failures)
