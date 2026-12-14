extends "res://characters/Traveler.gd"

func dress(_profile: Resource):
	block(Vector3(0,1.12,0),Vector3(.68,.68,.42),"332f3c",false)
	block(Vector3(0,1.20,.23),Vector3(.43,.36,.11),"8f431d",false)
	for i in 3:
		block(Vector3(0,1.11+i*.085,.30),Vector3(.29,.025,.025),"ffbd69",false,true)
	block(Vector3(0,1.66,0),Vector3(.47,.39,.5),"292b35",false)
	block(Vector3(0,1.87,-.025),Vector3(.51,.1,.56),"b3632e",false)
	block(Vector3(0,1.69,.254),Vector3(.36,.093,.047),"efa343",false,true)
	block(Vector3(0,1.69,.29),Vector3(.043,.093,.027),"292b35",false)
	for side in [-1,1]:
		for arm in [false,true]:
			var joint := Node3D.new()
			joint.position = Vector3(side*(.44 if arm else .18),1.44 if arm else .78,0)
			add_child(joint)
			var limb := block(Vector3(0,-.36,0),Vector3(.27,.71,.32),"633c36" if arm else "282c34",false)
			limb.reparent(joint,false)
			var plate := block(Vector3(0,-.49,.185),Vector3(.22,.24,.08),"be6c3c" if arm else "3d4552",false)
			plate.reparent(joint,false)
			limbs.append(joint)
	block(Vector3(0,1.13,-.32),Vector3(.34,.52,.27),"141a22",false)
	block(Vector3(0,1.24,-.47),Vector3(.19,.16,.04),"ff9450",false,true)

func pose_attack(progress: float):
	limbs[3].rotation.x -= sin(clampf(progress,0.0,1.0)*PI)*1.95
	limbs[3].rotation.z = sin(progress*PI)*.32
