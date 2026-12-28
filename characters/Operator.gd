extends "res://characters/Traveler.gd"

const NAVY := "191337"
const RED := "ff393e"
const SKIN := "ffc384"
var console := Node3D.new()

func attach(parent: Node3D, at: Vector3, size: Vector3, color: String):
	var part := block(at,size,color,false)
	part.reparent(parent,false)
	return part

func dress(profile: Resource):
	var blue: String = profile.get_meta("coat")
	block(Vector3(0,1.08,0),Vector3(.65,.66,.35),blue,false)
	block(Vector3(0,1.12,.186),Vector3(.34,.54,.032),"7184de",false)
	block(Vector3(0,1.34,-.125),Vector3(.70,.20,.36),NAVY,false)
	block(Vector3(0,.81,0),Vector3(.69,.11,.39),NAVY,false)
	block(Vector3(0,.81,.207),Vector3(.18,.115,.03),RED,false)
	block(Vector3(0,.81,.227),Vector3(.137,.072,.02),NAVY,false)
	block(Vector3(0,1.61,0),Vector3(.43,.38,.39),SKIN,false)
	block(Vector3(0,1.743,0),Vector3(.45,.075,.413),NAVY,false)
	block(Vector3(0,1.74,.211),Vector3(.452,.018,.014),RED,false)
	block(Vector3(0,1.624,.21),Vector3(.12,.016,.02),RED,false)
	block(Vector3(0,1.50,.205),Vector3(.19,.013,.014),NAVY,false).rotation.z = .12
	block(Vector3(.036,1.479,.204),Vector3(.053,.038,.012),"d66151",false).rotation.z = .22
	for side in [-1,1]:
		block(Vector3(.108*side,1.62,.213),Vector3(.184,.09,.021),RED,false).rotation.z = side*.095
		block(Vector3(.108*side,1.62,.228),Vector3(.151,.061,.016),NAVY,false).rotation.z = side*.095
		block(Vector3(.246*side,1.629,0),Vector3(.064,.2,.19),RED,false)
		block(Vector3(.277*side,1.629,0),Vector3(.038,.15,.15),NAVY,false)
		block(Vector3(.242*side,1.17,.2),Vector3(.16,.43,.093),blue,false)
		block(Vector3(.165*side,1.17,.25),Vector3(.018,.43,.012),RED,false)
		block(Vector3(.09*side,1.24,.217),Vector3(.014,.28,.012),NAVY,false)
		for arm in [false,true]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side*(.504 if arm else .176),1.4 if arm else .76,0)
			add_child(pivot)
			limbs.append(pivot)
			attach(pivot,Vector3(0,-.328,0),Vector3(.325,.655,.337),NAVY)
			attach(pivot,Vector3(0,-.63,0),Vector3(.34,.044,.356),RED)
			if arm:
				attach(pivot,Vector3(0,-.11,0),Vector3(.355,.23,.376),blue)
				attach(pivot,Vector3(0,-.12,.193),Vector3(.25,.176,.02),RED)
				attach(pivot,Vector3(0,-.31,0),Vector3(.329,.125,.342),SKIN)
				attach(pivot,Vector3(0,-.436,0),Vector3(.35,.124,.358),blue)
			else:
				attach(pivot,Vector3(0,-.69,.024),Vector3(.342,.136,.39),NAVY)
				attach(pivot,Vector3(0,-.735,.025),Vector3(.347,.03,.396),RED)
				for y in [-.16,-.51]:
					attach(pivot,Vector3(0,y,.174),Vector3(.329,.033,.025),RED).rotation.z = side*.26
				attach(pivot,Vector3(0,-.48,.19),Vector3(.154,.19,.034),RED).rotation.z = side*.18
	# Hamburger stack and tiny mascot.
	var y := 1.78
	for row in [[.055,.246,"e79a44"],[.061,.239,"763424"],[.025,.257,"ffdb38"],[.031,.263,"72c746"],[.095,.245,"f1ae55"]]:
		var layer := block(Vector3(0,y+row[0]*.5,0),Vector3.ONE,row[2],false)
		var bun := CylinderMesh.new()
		bun.height = row[0]
		bun.bottom_radius = row[1]
		bun.top_radius = .178 if row[0]>.09 else row[1]
		bun.radial_segments = 16
		layer.mesh = bun
		y += row[0]
	block(Vector3(0,2.108,0),Vector3(.144,.132,.14),"ffda35",false)
	for side in [-1,1]:
		block(Vector3(side*.033,2.126,.073),Vector3(.011,.026,.01),NAVY,false)
	block(Vector3(0,2.083,.073),Vector3(.06,.009,.01),NAVY,false)
	rig_survivor()
	for part in find_children("*", "MeshInstance3D", true, false):
		part.mesh = null
	preload("res://characters/MilestoneModel.gd").attach(self, preload("res://assets/milestone_4_007n7.glb"), false)
	register_outfit("res://assets/hacker.glb")
	torso_pivot.add_child(console)
	console.position = Vector3(.16,.47,.77)
	attach(console,Vector3.ZERO,Vector3(.66,.405,.026),RED)
	attach(console,Vector3.ZERO,Vector3(.627,.37,.032),"18161e")
	for side in [-1,1]:
		var title := Label3D.new()
		title.text = "c00lgui\nxddd"
		title.font_size = 42
		title.pixel_size = .0028
		title.outline_size = 0
		title.position.z = side*.019
		title.rotation.y = PI if side<0 else 0
		console.add_child(title)
	console.hide()

func pose_attack(pose: float):
	console.visible = pose>=4 and pose<=5
	if console.visible:
		var weight := smoothstep(4,4.18,pose)*(1-smoothstep(4.78,5,pose))
		console.scale = Vector3.ONE*maxf(.01,weight)
		limbs[3].rotation.x = -1.41*weight
		limbs[3].rotation.z = -.28*weight
		neck_pivot.rotation.x += .2*weight
