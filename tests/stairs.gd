extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var map := preload("res://maps/NewGlassHouses.gd").new()
	root.add_child(map)
	var actor := CharacterBody3D.new()
	actor.floor_snap_length = .35
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .36
	capsule.height = 1.9
	collider.shape = capsule
	collider.position.y = .95
	actor.add_child(collider)
	root.add_child(actor)
	var failures := 0
	for pair in [
		[Vector3(-27.4,0,38), Vector3(-27.4,2.8,46)],
		[Vector3(23,0,-13), Vector3(34,4,-13)],
		[Vector3(25.8,0,-17), Vector3(25.8,.4,-13)],
		[Vector3(25.8,0,-9), Vector3(25.8,.4,-13)],
		[Vector3(38,4,-12), Vector3(38,7.6,-27)],
		[Vector3(43,4,-12), Vector3(43,7.6,-27)],
		[Vector3(21,0,37.2), Vector3(25,.8,37.2)],
		[Vector3(38,0,14), Vector3(38,.8,18)],
		[Vector3(29,8,52), Vector3(25,8.8,52)],
		[Vector3(47,.8,55), Vector3(31,8,55)]
	]:
		for i in 2:
			actor.position = pair[i]+Vector3.UP*.04
			var target: Vector3 = pair[1-i]
			var direction := (target-actor.position).slide(Vector3.UP).normalized()
			for frame in 360:
				await physics_frame
				actor.velocity = direction*4 + Vector3.DOWN*.4
				actor.move_and_slide()
				if actor.position.distance_to(target)<.15: break
			if actor.position.distance_to(target)>.15:
				print("Blocked at ",actor.position," heading to ",target)
				failures += 1
	# Walk continuously through either doorway, around the counter and upstairs.
	for path in [
		[Vector3(21,0,37.2), Vector3(26,.8,37.2), Vector3(36,.8,46)],
		[Vector3(38,0,14), Vector3(38,.8,19), Vector3(50,.8,29), Vector3(50,.8,45)]
	]:
		path.append_array([Vector3(47,.8,50), Vector3(47,.8,55), Vector3(29,8,55)])
		actor.position = path[0]+Vector3.UP*.04
		for target in path.slice(1):
			for frame in 300:
				await physics_frame
				actor.velocity = actor.position.direction_to(target).slide(Vector3.UP).normalized()*6 + Vector3.DOWN*.4
				actor.move_and_slide()
				if actor.position.distance_to(target)<.15: break
			if actor.position.distance_to(target)>.15:
				print("Interior blocked at ",actor.position," heading to ",target)
				failures += 1
				break
	print("Stair failures: ",failures)
	quit(failures)
