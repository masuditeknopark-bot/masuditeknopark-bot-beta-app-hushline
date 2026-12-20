extends "res://characters/Traveler.gd"

# The face points toward +Z. Limbs are rigged in the same order as Traveler.
func dress(profile: Resource):
	var coat: String = profile.get_meta("coat","487972")
	var canvas := "e3e2cf"
	var leather := "1a2834"
	block(Vector3(0,1.09,0),Vector3(.64,.68,.39),coat,false)
	block(Vector3(0,1.22,.208),Vector3(.66,.34,.035),canvas,false)
	block(Vector3(0,1.32,0),Vector3(.72,.17,.45),canvas,false)
	block(Vector3(0,.84,0),Vector3(.68,.135,.43),leather,false)
	block(Vector3(0,.84,.227),Vector3(.115,.08,.03),"e9c176",false)
	block(Vector3(0,1.11,.221),Vector3(.021,.51,.015),leather,false)
	_cross(Vector3(-.164,1.22,.235),.14,"ae2b3e")
	# Medic bag and two doses visible in third person.
	block(Vector3(0,1.12,-.29),Vector3(.54,.55,.25),"273d3c",false)
	block(Vector3(0,1.12,-.42),Vector3(.40,.35,.036),canvas,false)
	_cross(Vector3(0,1.12,-.446),.24,"d3424f")
	block(Vector3(0,1.62,0),Vector3(.448,.415,.408),"784433",false)
	block(Vector3(0,1.635,.21),Vector3(.476,.16,.064),leather,false)
	block(Vector3(0,1.6,.245),Vector3(.32,.045,.015),"79f4da",false,true)
	block(Vector3(0,1.50,.207),Vector3(.35,.128,.126),"296969",false)
	block(Vector3(0,1.82,0),Vector3(.54,.2,.51),canvas,false)
	block(Vector3(0,1.725,.075),Vector3(.57,.038,.47),coat,false)
	_cross(Vector3(0,1.823,.262),.134,"b6253b")
	for side in [-1,1]:
		block(Vector3(side*.278,1.15,-.339),Vector3(.083,.34,.107),"70daba",false,true)
		block(Vector3(side*.278,1.34,-.339),Vector3(.083,.065,.107),leather,false)
		block(Vector3(side*.21,.862,.216),Vector3(.15,.186,.1),"a48058",false)
		block(Vector3(side*.24,1.604,-.068),Vector3(.07,.19,.276),coat,false)
		for arm in [false,true]:
			var joint := Node3D.new()
			joint.position = Vector3(side*(.466 if arm else .17),1.4 if arm else .76,0)
			add_child(joint)
			limbs.append(joint)
			var part := block(Vector3(0,-.326,0),Vector3(.26 if arm else .3,.636,.324),canvas if arm else "354358",false)
			part.reparent(joint,false)
			var cuff := block(Vector3(0,-.455,0),Vector3(.272 if arm else .306,.075,.334),coat if arm else leather,false)
			cuff.reparent(joint,false)
			var tip := block(Vector3(0,-.651,.036),Vector3(.245 if arm else .309,.216,.37),leather,false)
			tip.reparent(joint,false)

	rig_survivor()

func _cross(at: Vector3, extent: float, tint: String):
	block(at,Vector3(extent,extent*.33,.014),tint,false)
	block(at,Vector3(extent*.33,extent,.016),tint,false)

func pose_attack(progress: float):
	var swing := sin(clampf(progress,0,1)*PI)
	torso_pivot.rotation.y += .32*swing
	limbs[1].rotation.x += .43*swing
	limbs[3].rotation.x -= swing*2.0
	limbs[3].rotation.z = swing*.48
