extends "res://characters/Dummy.gd"

var blade: MeshInstance3D
var guard: MeshInstance3D
var focus := Node3D.new()
var shot_prop := Node3D.new()

func dress(profile: Resource):
	build_body(profile)
	var strap := "252630"
	var steel := "323c42"
	var armor := "505c4e"
	var trim := "d39258"
	block(Vector3(0,1.912,0),Vector3(.507,.177,.485),armor,false)
	block(Vector3(0,1.843,.036),Vector3(.544,.06,.523),steel,false)
	block(Vector3(0,1.921,.25),Vector3(.058,.13,.02),trim,false)
	block(Vector3(0,1.12,0),Vector3(.756,.562,.442),steel,false)
	block(Vector3(0,1.18,.238),Vector3(.56,.295,.042),armor,false)
	block(Vector3(0,1.15,-.257),Vector3(.603,.471,.09),armor,false)
	block(Vector3(0,1.15,-.313),Vector3(.224,.075,.032),trim,false)
	block(Vector3(0,.824,0),Vector3(.759,.132,.454),strap,false)
	for side in [-1,1]:
		block(Vector3(side*.25,1.369,0),Vector3(.109,.245,.462),strap,false)
		block(Vector3(side*.25,1.298,.24),Vector3(.125,.081,.039),trim,false)
		block(Vector3(side*.21,.974,.258),Vector3(.188,.192,.108),armor,false)
	for i in limbs.size():
		var arm := i%2!=0
		var pad := block(Vector3(0,-.136 if arm else -.47,0),Vector3(.367,.197,.393),armor if arm else steel,false)
		pad.reparent(limbs[i],false)
		var cuff := block(Vector3(0,-.63,.006),Vector3(.366,.216,.404),strap,false)
		cuff.reparent(limbs[i],false)
	blade = block(Vector3(.08,-.88,.15),Vector3(.1,.76,.065),"b9d0d2",false)
	blade.reparent(limbs[3],false)
	guard = block(Vector3(.08,-.55,.15),Vector3(.29,.065,.12),trim,false)
	guard.reparent(limbs[3],false)

	# A stylized, luminous long-range prop appears only during Shot!
	add_child(shot_prop)
	shot_prop.hide()
	shot_prop.position = Vector3(.245,1.4,.49)
	for section in [
		[Vector3(0,0,-.28),Vector3(.16,.19,.39),armor],
		[Vector3(0,.015,.08),Vector3(.18,.17,.42),strap],
		[Vector3(0,.06,.58),Vector3(.092,.092,.73),steel],
		[Vector3(0,.16,.04),Vector3(.118,.128,.38),steel],
		[Vector3(0,.16,-.15),Vector3(.099,.103,.03),"94f4dc"],
		[Vector3(0,.06,.94),Vector3(.126,.126,.09),trim],
		[Vector3(0,.06,.99),Vector3(.074,.074,.02),"94f4dc"]
	]:
		var piece := block(section[0],section[1],section[2],false,section[2]=="94f4dc")
		piece.reparent(shot_prop,false)
	# The suspended rune condenses to a point on Shot! release.
	add_child(focus)
	focus.hide()
	focus.position = Vector3(.245,1.46,1.51)
	for i in 8:
		var theta := TAU*i/8
		var part := block(Vector3(.28*cos(theta),.28*sin(theta),0),Vector3(.041,.197,.08),"fda97e",false,true)
		part.rotation.z = theta
		part.reparent(focus,false)
	var core := block(Vector3.ZERO,Vector3(.102,.102,.102),"ffffc0",false,true)
	core.rotation.z = PI*.25
	core.reparent(focus,false)

	rig_survivor()

func pose_attack(progress: float):
	var channeling := progress>=2
	blade.visible = not channeling
	guard.visible = not channeling
	focus.visible = channeling and progress<=3
	shot_prop.visible = focus.visible
	limbs[1].rotation.z = 0
	if not channeling:
		limbs[3].rotation.x = -.55+.55*limbs[3].rotation.x - sin(progress*PI)*1.7
		torso_pivot.rotation.y += .38*sin(progress*TAU)
		limbs[3].rotation.z = sin(progress*PI)*.55
		return
	var t := progress-2 if focus.visible else progress-4
	var lift := smoothstep(0,.27,t)*(1-smoothstep(.85,1,t))
	for i in [1,3]:
		limbs[i].rotation.x = lerpf(limbs[i].rotation.x,-1.53 if focus.visible else -1.85,lift)
		limbs[i].rotation.z = (1 if i==1 else -1)*lift*(.44 if focus.visible else .61)
	if focus.visible:
		focus.scale = Vector3.ONE*maxf(.001,lift*(1.25-.62*t))
		focus.rotation.z = TAU*t
