extends "res://tests/azure_match.gd"

func run():
	var server := Match.new()
	server.authoritative = true
	server.roles = {1:1,2:0,3:4}
	server.local_peer = 0
	root.add_child(server)
	var k = server.fighters[1]
	var guide := preload("res://UI/AbilityGuide.gd").new()
	root.add_child(guide)
	for lang in 3:
		guide.Prefs.data["language"] = lang
		guide.open_for(1,k.profile)
		check("SWAP MODE" in guide.dialog_text and "CORRUPT NATURE" in guide.dialog_text,"Guide %d" % lang)
		guide.hide()
	var a = server.fighters[2]
	var b = server.fighters[3]
	for actor in server.fighters.values():
		if "ai_enabled" in actor:
			actor.ai_enabled = false
			actor.position = Vector3(-60,.05,0)
	k.position = Vector3(57,.05,12)
	a.position = Vector3(57,.05,8)
	b.position = Vector3(57,.05,5)
	var hp: int = b.health.current
	await frames(8)
	k.cast_skill(0)
	await frames(10)
	check(a.health.current == 100 and k.timers[0]>1.8,"Tag cooldown and empty strike")
	a.position.z = 10.6
	await frames(15)
	check(a.health.current == 74,"Tag linger hits once")
	a.position.z = 8
	k.cast_skill(1)
	await frames(25)
	check(a.health.current==59 and b.health.current==hp-15,"Phase pierces both targets once")
	check(a.condition.slow_left>3 and b.reveal_left>9 and k.timers[1]>12,"Corrupt Nature debuffs")
	k.cast_skill(4)
	check(k.ricochet and k.timers[1]>12,"Swap preserves cooldown")
	k.timers[1] = 0
	k.cast_skill(1)
	await frames(24)
	check(a.health.current==44 and b.health.current==hp-15,"Ricochet stops on first target")
	k.cast_skill(2)
	await frames(26)
	check(a.health.current==12 and a.health.burn_ticks==8 and k.dash_left==0 and a.position.z<7,"Override stops, burns and knocks back")
	a.health.current = 100
	a.health.burn_ticks = 0
	k.position = Vector3(57,.05,-148)
	k.timers[2] = 0
	k.cast_skill(2)
	await frames(25)
	check(k.recast_left>1 and k.displayed_times()[2]==0,"Wall opens recast")
	k.pivot.rotation.y = PI
	k.cast_skill(2)
	await frames(5)
	check(k.recasts==1 and absf(k.velocity.z-33.6)<.1,"Recast speed")
	await frames(56)
	check(k.condition.helpless_left>2 and is_equal_approx(k.condition.speed_factor(),.9),"Miss penalty")
	await frames(181)
	k.position = Vector3(57,.05,12)
	k.pivot.rotation.y = 0
	k.pivot.rotation.x = 0
	a.position = Vector3(57,.05,8)
	b.position = Vector3(59,.05,6)
	k.cast_skill(3)
	await frames(95)
	check(k.couriers.size()==2 and k.couriers[0].spawn_left>0 and k.couriers[0].health.current==20,"Two summoning couriers")
	k.cast_skill(3)
	check(k.order_target == a and k.timers[3]>48,"Delivery retarget keeps cooldown")
	await frames(120)
	check(a.health.current<=70 and a.condition.slow_left>0 and a.reveal_left>6,"Couriers hit ordered target")
	var brick := preload("res://gameplay/CorruptNature.gd").new()
	brick.ricochet = true
	brick.position = Vector3(57,1,-149)
	server.add_child(brick)
	await frames(5)
	check(brick.bounces==1 and brick.heading.z>0 and brick.speed>22,"Wall reflects and accelerates brick")
	brick.position.z = -149
	brick.heading = Vector3.FORWARD
	await frames(5)
	check(brick.bounces==2 and brick.get_meta("effect")=="corrupt_fire","Second bounce lights brick")
	a.position = Vector3(57,0,-146)
	b.position = Vector3(58,0,-146)
	var before: int = b.health.current
	await frames(9)
	check(not is_instance_valid(brick) and b.health.current==before and b.health.burn_ticks==3 and b.condition.slow_left==0,"Splash only burns bystanders")
	k.position = Vector3(57,.05,12)
	k.pivot.rotation.y = 0
	a.position = Vector3(57,.05,10.6)
	a.health.burn_ticks = 0
	a.health.current = 100
	k.cast_skill(5)
	await frames(175)
	check(k.casting==5 and k.damage_multiplier()==1 and k.timers[5]>51,"Demonic charges for three seconds")
	await frames(7)
	check(k.stamina.maximum==120 and a.condition.darkness_left>9.8 and k.damage_multiplier()==2,"Demonic activates")
	k.cast_skill(0)
	await frames(9)
	check(a.health.current==48,"Demonic doubles Tag")
	await frames(600)
	check(k.damage_multiplier()==1 and k.stamina.maximum==115 and a.condition.darkness_left==0,"Demonic expires")
	quit(failures)
