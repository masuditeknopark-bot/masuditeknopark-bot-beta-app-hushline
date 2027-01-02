extends "res://tests/azure_match.gd"

func run():
	var server := Match.new()
	server.authoritative = true
	server.roles = {1:10,2:0,3:4,4:3}
	server.local_peer = 0
	root.add_child(server)
	var noli = server.fighters[1]
	var victim = server.fighters[2]
	noli.position = Vector3(57,.05,12)
	victim.position = Vector3(57,.05,7)
	await frames(10)
	var hp: int = victim.health.current
	victim.position.x += 1.45
	noli.pivot.rotation.x = -.14
	noli.cast_skill(2)
	check(is_equal_approx(noli.windup_left,1.5),"Nova charges for 1.5 seconds")
	await frames(89)
	check(victim.health.current == hp,"Nova cannot hit during windup")
	await frames(2)
	check(victim.health.current == hp,"Nova must travel before hitting")
	await frames(25)
	check(victim.health.current == hp-15,"Nova hits in expanded radius")
	check(absf(victim.position.x-57)<.1,"Nova pulls survivor to impact center")
	victim.position = Vector3(57,.05,7)
	var other = server.fighters[3]
	var other_hp: int = other.health.current
	other.position = Vector3(57,.05,4)
	var mask: int = noli.collision_mask
	victim.health.maximum = 250
	victim.health.current = 250
	noli.perform_skill(1,Vector3.FORWARD)
	check(noli.dash_left == 8.0,"Rush lasts up to eight seconds")
	await frames(1)
	check(is_equal_approx(noli.velocity.length(),noli.profile.get_meta("run")*2.0),"Rush uses double sprint speed")
	await frames(17)
	check(victim.health.current == 220 and noli.dash_left > 0,"One hit during continuous contact")
	var stopped: Vector3 = noli.position
	await frames(7)
	check(stopped.z > victim.position.z and absf(noli.position.z-stopped.z)<.01,"Rush stops before survivor")
	noli.pivot.rotation.y = PI/2
	other.position = stopped + Vector3.LEFT*3
	await frames(16)
	check(other.health.current == other_hp-30 and noli.dash_left > 0,"Rush chains to another survivor")
	check(noli.collision_mask == mask,"Restore fighter collision mask")
	noli.pivot.rotation.y = 0
	victim.position = noli.position + Vector3.FORWARD*2
	await frames(23)
	check(victim.health.current == 130 and noli.dash_left == 0,"A-B-A deals triple damage on return and ends Rush")
	other.position = Vector3(45,.05,4)
	noli.position = Vector3(57,.05,12)
	victim.position = noli.position + Vector3.FORWARD*2
	noli.perform_skill(1,Vector3.FORWARD)
	await frames(5)
	check(victim.health.current == 100 and noli.dash_left > 0,"New Rush resets combo")
	noli.dash_left = 0
	noli.position = Vector3(57,.05,8.5)
	victim.position = Vector3(57,.05,7)
	victim.health.current = hp-45
	noli.perform_skill(0,Vector3.FORWARD)
	check(victim.health.current == hp-67,"Slash")
	noli.pivot.rotation.y = -PI/2
	noli.cast_skill(3)
	check(noli.casting == -1 and noli.timers[3] == 0,"Empty aim keeps Observant ready")
	var station = server.objectives.machines[4]
	noli.pivot.rotation.y = Vector3.FORWARD.signed_angle_to((station.position-noli.position).slide(Vector3.UP).normalized(),Vector3.UP)
	noli.cast_skill(3)
	check(noli.destination == station,"Observant locks aimed generator")
	noli.pivot.rotation.y = 0
	await frames(86)
	check(noli.position.distance_to(station.position)>5,"No teleport before 1.45 seconds")
	await frames(2)
	check(noli.position.distance_to(station.position)<2 and victim.reveal_left>4.9,"Observant teleports and reveals survivors")
	check(noli.aimed_station(noli.position.direction_to(station.position)) != station,"Skip nearby generator")
	var next = server.objectives.machines[1]
	noli.pivot.rotation.y = Vector3.FORWARD.signed_angle_to((next.position-noli.position).slide(Vector3.UP).normalized(),Vector3.UP)
	noli.timers[3] = 0
	noli.cast_skill(3)
	check(noli.destination == next,"Second generator selected")
	noli.condition.stun(.2)
	await frames(90)
	check(noli.destination == null and noli.position.distance_to(station.position)<2,"Stun cancels teleport")
	noli.timers[3] = 0
	noli.cast_skill(3)
	await frames(88)
	check(noli.position.distance_to(next.position)<2,"Teleport between generators")
	var model = noli.avatar
	model.animate(0,1.)
	model.pose_attack(1.)
	check(model.rig.position.y>0 and model.orb.position.y>1.7,"Hover and raised Void Star")
	model.pose_skill(3,1.)
	check(model.orb.position.x==0,"Observant centers the orb")
	model.animate(10.2,1.)
	model.pose_skill(4,1.)
	check(model.rig.rotation.x>1. and model.orb.position.z>1.,"Rush leans and leads with orb")
	model.animate(0,1.)
	check(model.rig.rotation.x<.1 and model.orb.position.x<0,"Return to idle")
	quit(failures)
