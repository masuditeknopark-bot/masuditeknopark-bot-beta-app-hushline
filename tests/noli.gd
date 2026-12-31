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
	noli.perform_skill(2,Vector3.FORWARD)
	check(victim.health.current == hp-15,"Nova")
	noli.perform_skill(3,Vector3.FORWARD)
	check(victim.reveal_left == 5,"Observant")
	noli.perform_skill(1,Vector3.FORWARD)
	await frames(18)
	check(victim.health.current == hp-45,"Rush hits once")
	noli.perform_skill(0,Vector3.FORWARD)
	check(victim.health.current == hp-67,"Slash")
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
