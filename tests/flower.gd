extends "res://tests/azure_match.gd"

func run():
	var server := Match.new()
	server.authoritative = true
	server.roles = {1:7,2:0,3:4,4:3}
	server.local_peer = 0
	root.add_child(server)
	var flower = server.fighters[1]
	var victim = server.fighters[2]
	var other = server.fighters[3]
	flower.position = Vector3(57,.05,12)
	victim.position = Vector3(57,.05,7.1)
	other.position = Vector3(57,.05,29)
	await frames(10)
	flower.cast_skill(2)
	check(not flower.choosing,"Skin locked without kills")
	flower.cast_skill(1)
	check(victim.reveal_left==5 and flower.timers[1]==10,"Chase reveal")
	victim.health.current = 20
	server.queue_ability(1,0,0.0)
	await frames(55)
	check(victim.health.current==20,"Slash windup")
	await frames(10)
	check(flower.victims.size()==1,"Slash unlocks body")
	server.queue_ability(1,2,0)
	await frames(2)
	check(flower.choosing and flower.timers[2]==0,"Select while moving")
	var bot = server.fighters[-1]
	bot.position = flower.position + Vector3.RIGHT*2
	bot.brain.alert_left = 2
	bot.brain.visible = true
	server.queue_ability(1,3,0)
	await frames(3)
	check(flower.disguised and flower.timers[2]>43 and flower.avatar.current==0,"Skin starts cooldown on choice")
	check(bot.brain.fooled and not bot.brain.visible and not bot.brain.running and bot.brain.alert_left==0,"Bot ignores disguised Flower at 2m")
	bot.ai_enabled = false
	bot.position = Vector3(-50,0,30)
	var state = server.snapshot_for(1)
	check(state[18][0]=="HIT" and state[0][0][18]==0,"Replicate disguise")
	var replica = preload("res://multiplayer/AvatarReplica.gd").new()
	replica.profile = flower.profile
	root.add_child(replica)
	replica.apply_pose(state[0][0],1)
	check(replica.model.current==0 and not replica.model.shell.visible,"Remote disguise hides original model")
	var music = preload("res://audio/TerrorMusic.gd")
	check(music.killer_name(flower)=="","Disguise silences chase")
	server.queue_ability(1,1,0)
	await frames(33)
	check(not flower.disguised and other.health.current==60,"Explode and revert")
	bot.position = flower.position + Vector3.RIGHT*2
	bot.brain.steer(bot,.016)
	check(not bot.brain.fooled and bot.brain.alert_left>0,"Bot detects Flower after reveal")
	bot.position = Vector3(-50,0,30)
	flower.timers[2]=0
	flower.cast_skill(2)
	flower.cast_skill(3)
	other.position = Vector3(57,.05,7.1)
	flower.cast_skill(0)
	await frames(8)
	check(not flower.disguised and other.health.current>=35 and other.health.current<=50,"Hit reverts after damage")
	flower.timers[2]=0
	flower.cast_skill(2)
	flower.cast_skill(3)
	await frames(603)
	check(not flower.disguised and flower.return_left>.8,"Timeout transforms for one second")
	await frames(65)
	flower.timers[2]=0
	flower.cast_skill(2)
	flower.cast_skill(3)
	flower.condition.stun(2.0)
	await frames(3)
	check(not flower.disguised and flower.condition.is_stunned(),"Stun breaks disguise")
	flower.stamina.current=130
	for i in 360:
		flower.stamina.step(1.0/60,true,false)
	check(flower.stamina.exhausted,"Six second sprint")
	replica.queue_free()
	server.queue_free()
	await frames(3)
	quit(failures)
