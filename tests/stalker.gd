extends "res://tests/azure_match.gd"
const Stalker := preload("res://gameplay/StalkerController.gd")
func run():
	var server := Match.new()
	server.authoritative = true
	server.roles = {1:11,2:0}
	server.local_peer = 0
	root.add_child(server)
	var s = server.fighters[1]
	check(s.meshes.size()==11 and s.avatar.neck_pivot.get_child_count()==1,"GLB body and head without backdrop")
	s.avatar.animate(7.84,.2)
	check(s.avatar.elbows[0].rotation.x < -.1 and maxf(s.avatar.knees[0].rotation.x,s.avatar.knees[1].rotation.x)>0,"Running bends elbows and knees")
	var arm: float = s.avatar.limbs[1].rotation.x
	s.avatar.pose_attack(.375)
	check(s.avatar.limbs[1].rotation.x < arm-1,"Slash swings the imported arm")
	var music := preload("res://audio/TerrorMusic.gd").new()
	root.add_child(music)
	var track := "res://audio/RAVAGE_Chase.mp3"
	check(load(track).get_length()>0,"RAVAGE audio imported")
	s.cloak = 0
	music.update_music(18,false,.016,music.killer_name(s))
	check(music.current_track=="","Stalker has no proximity phases")
	music.update_music(6,true,.016,music.killer_name(s))
	check(music.current_track==track,"Visible Stalker plays RAVAGE")
	s.cloak = .85
	music.update_music(6,true,.016,music.killer_name(s))
	check(music.current_track=="" and music.chase_left==0,"Stealth cuts chase immediately")
	music.update_music(6,false,.016,music.killer_name(s),"Noob")
	check(music.current_track=="res://audio/lms_noob.mp3","Stealth preserves LMS")
	music.free()
	var guide := preload("res://UI/AbilityGuide.gd").new()
	root.add_child(guide)
	for lang in 3:
		guide.Prefs.data["language"] = lang
		guide.open_for(11,s.profile)
		check("NIGHTFALL" in guide.dialog_text and "MUTILATION" in guide.dialog_text,"Stalker guide %d" % lang)
		guide.hide()
	var n = server.fighters[2]
	s.position = Vector3(57,.05,12)
	n.position = Vector3(57,.05,10.5)
	await frames(5)
	n.condition.invisible_left = .15
	await frames(2)
	var count := 0
	for m in n.meshes:
		if not m.mesh: continue
		for i in m.mesh.get_surface_count():
			if m.get_active_material(i).albedo_color.a <= .151: count += 1
	check(count>0 and count>=n.meshes.size(),"Noob imported surfaces fade")
	await frames(10)
	check(not n.meshes[0].has_meta("ghost_restore"),"Noob restored")
	var hp: int = n.health.current
	s.perform_skill(0,Vector3.BACK)
	check(s.strikes==0,"Miss cannot precharge Stalker combo")
	for i in 3: s.perform_skill(0,Vector3.FORWARD)
	check(n.health.current==hp-30,"Three-hit slash")
	n.position.z = 10.5
	s.perform_skill(1,Vector3.FORWARD)
	check(n.health.current==hp-55 and n.condition.helpless_left==5,"Mutilation")
	n.position.z = 8.7
	n.condition.helpless_left = 0
	s.perform_skill(1,Vector3.FORWARD)
	check(n.health.current==hp-65 and n.condition.helpless_left==3,"Outer Mutilation lockout")
	n.health.heal(10)
	n.position.z = 10.5
	s.perform_skill(4,Vector3.FORWARD)
	check(n.condition.darkness_left==12,"Nightfall")
	s.perform_skill(3,Vector3.FORWARD)
	await frames(2)
	s.perform_skill(3,Vector3.FORWARD)
	await frames(12)
	check(n.health.current==hp-75,"Telekinesis")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(5,7,.2)
	wall.add_child(shape)
	wall.position = Vector3(57,3,8.5)
	server.add_child(wall)
	n.position.x = 55
	s.pivot.rotation.x = .3
	await frames(2)
	s.perform_skill(2,Vector3.FORWARD)
	await frames(4)
	check(s.attached and s.position.y>1,"Wall grab")
	s.cast_skill(0)
	await frames(30)
	check(s.is_on_floor() and n.health.current==hp-90,"Ground slam")
	quit(failures)
