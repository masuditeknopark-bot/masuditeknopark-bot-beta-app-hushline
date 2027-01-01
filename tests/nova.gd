extends "res://tests/azure_match.gd"

func run():
	var server := Match.new()
	server.authoritative = true
	server.roles = {1:10,2:0,3:4}
	server.local_peer = 0
	root.add_child(server)
	var noli = server.fighters[1]
	var left = server.fighters[2]
	var right = server.fighters[3]
	noli.position = Vector3(57,.05,12)
	left.position = Vector3(56,.05,3)
	right.position = Vector3(62,.05,3)
	noli.camera = Camera3D.new()
	noli.pivot.add_child(noli.camera)
	noli.camera.position.z = 3.5
	await frames(5)
	var hp: int = left.health.current
	var hp2: int = right.health.current
	noli.pivot.rotation.x = -.5
	noli.cast_skill(2)
	await frames(80)
	noli.pivot.rotation.x = .32
	await frames(35)
	check(left.health.current == hp and right.health.current == hp2,"Upward aim at release clears both survivors")
	noli.pivot.rotation.x = -.08
	noli.perform_skill(2,Vector3.FORWARD)
	await frames(8)
	check(left.health.current == hp and right.health.current == hp2,"Blast radius does not trigger a distant orb")
	await frames(28)
	check(left.health.current == hp-15 and right.health.current == hp2-15,"One Nova hits both survivors once")
	check(left.position.x > 56.3 and right.position.x < 58.0,"Both survivors drawn inward")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(5,4,.2)
	wall.add_child(shape)
	wall.position = Vector3(57,1.5,8.5)
	server.add_child(wall)
	left.position = Vector3(57,.05,8)
	await frames(3)
	noli.perform_skill(2,Vector3.FORWARD)
	await frames(35)
	check(left.health.current == hp-15 and left.position.z < 8.4,"Wall blocks damage and pull")
	# Place the nearest edge of each survivor capsule 1 cm inside/outside the blast.
	left.set_physics_process(false)
	right.set_physics_process(false)
	wall.position.y = 30
	var center := Vector3(57,30,8.61)
	left.position = center + Vector3(-.8,0,.6)*(7.27+left.capsule.radius) - Vector3.UP*.95
	right.position = center + Vector3(1,0,.1).normalized()*(7.29+right.capsule.radius) - Vector3.UP*.95
	await frames(2)
	var nova := preload("res://gameplay/Nova.gd").new()
	server.add_child(nova)
	nova.launch(center+Vector3.BACK*3,center)
	await frames(22)
	check(left.health.current == hp-30 and left.position.distance_to(center-Vector3.UP*.95)<.7,"Wall impact pulls a capsule at 7.27 m to the center")
	check(right.health.current == hp2-15 and right.position.x > 64,"Wall impact misses a capsule at 7.29 m")
	left.position = Vector3(57,.05,8)
	left.set_physics_process(true)
	wall.queue_free()
	await frames(3)
	noli.pivot.rotation.x = -.95
	noli.perform_skill(2,Vector3.FORWARD)
	await frames(36)
	check(left.health.current == hp-30,"Downward shot hits ground before survivor")
	quit(failures)
