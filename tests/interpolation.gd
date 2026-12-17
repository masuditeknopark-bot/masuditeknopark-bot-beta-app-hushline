extends "res://tests/phase1.gd"

const Replica := preload("res://multiplayer/AvatarReplica.gd")
const Profile := preload("res://characters/survivors/dummy.tres")

func pose(x: float) -> Array:
	return [1,0,Vector3(x,0,0),0.0,6.0,1.0,1.0,false,false]

func run():
	var hud := preload("res://UI/Touch.gd").new()
	root.add_child(hud)
	await process_frame
	touch(hud,0,hud.center()+Vector2(5,4),true)
	check(hud.stick.is_zero_approx(),"joystick rejects small center drift")
	touch(hud,1,Vector2(650,300),true)
	touch(hud,2,Vector2(760,280),true)
	check(hud.fingers.values().count("look")==1,"camera follows only one finger at a time")
	for fps in [30,60,90,120]:
		var avatar := Replica.new()
		avatar.profile = Profile
		root.add_child(avatar)
		var tick := 0
		var previous := 0.0
		var smooth := true
		for frame in range(fps*2):
			# 20 network samples/s with +/- one server tick of jitter.
			var clock: float = frame * 60.0/fps
			while tick + (1 if tick%6==3 else 0) <= clock:
				avatar.apply_pose(pose(tick*.1),tick)
				tick += 3
			avatar.advance(1.0/fps)
			var step := avatar.position.x-previous
			if clock > 9 and absf(step-6.0/fps)>.001:
				smooth = false
			previous = avatar.position.x
		check(smooth,"uniform motion with uneven packet arrivals at %d Hz" % fps)
		avatar.apply_pose(pose(-10),tick-6)
		avatar.advance(1.0/fps)
		check(avatar.position.x>=previous,"ignore delayed packets at %d Hz" % fps)
		avatar.apply_pose(pose(-30),tick)
		check(avatar.position.x==-30 and avatar.samples.size()==1,"clear history on teleport at %d Hz" % fps)
		avatar.queue_free()
	var fighter := Replica.new()
	fighter.profile = Profile
	root.add_child(fighter)
	var stunned := pose(0)
	stunned.append_array([false,true])
	fighter.apply_pose(stunned,1)
	fighter.advance(.2)
	check(fighter.model.rotation.x>.3,"replicated stun leans the avatar forward")
	fighter.apply_pose(pose(0),30)
	fighter.advance(.2)
	check(is_zero_approx(fighter.model.rotation.x),"replicated stun pose recovers")
	quit(failures)
