extends "res://characters/Traveler.gd"

func dress(_profile: Resource):
	var coat := "262539"
	var trim := "736487"
	var signal_green := "83e998"
	block(Vector3(0,1.05,0),Vector3(.54,.63,.32),coat,false)
	block(Vector3(0,1.28,0),Vector3(.75,.15,.43),trim,false)
	for side in [-1,1]:
		var lapel := block(Vector3(side*.123,1.125,.18),Vector3(.06,.38,.13),signal_green,false,true)
		lapel.rotation.z = side*.27
	var head := block(Vector3(0,1.61,0),Vector3(.37,.41,.37),"343347",false)
	head.rotation.y = PI*.25
	var visor := block(Vector3(0,1.64,.20),Vector3(.25,.092,.14),signal_green,false,true)
	visor.rotation.z = -.17
	block(Vector3(-.19,1.91,0),Vector3(.08,.16,.1),trim,false).rotation.z = -.3
	block(Vector3(.19,1.91,0),Vector3(.08,.16,.1),trim,false).rotation.z = .3
	for side in [-1,1]:
		block(Vector3(side*.22,.73,-.15),Vector3(.22,.4,.24),trim,false).rotation.z = side*.15
		for arm in [false,true]:
			var joint := Node3D.new()
			joint.position = Vector3(side*(.39 if arm else .15),1.28 if arm else .75,0)
			add_child(joint)
			var limb := block(Vector3(0,-.34,0),Vector3(.18,.64,.2),coat,false)
			limb.reparent(joint,false)
			limbs.append(joint)
			var cuff := block(Vector3(0,-.55,.016),Vector3(.21,.13,.25),trim,false)
			cuff.reparent(joint,false)
	var blade := block(Vector3(.10,-.85,.12),Vector3(.07,.42,.075),signal_green,false,true)
	blade.rotation.z = -.25
	blade.reparent(limbs[3],false)

func pose_attack(progress: float):
	limbs[3].rotation.x -= sin(clampf(progress,0,1)*PI)*2.05
	limbs[3].rotation.z = sin(progress*PI)*.51
