extends "res://characters/Dummy.gd"

var blade: MeshInstance3D
var guard: MeshInstance3D
var focus := Node3D.new()
var shot_prop := Node3D.new()

# Revolve a profile around the vertical axis. The brim curls up on one side.
func millinery(rows: Array, height: float, tint: String, brim := false, pinch := false):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	for row in rows:
		var ring := PackedVector3Array()
		for i in 48:
			var a := TAU*i/48
			var x: float = row.x*sin(a)
			var y: float = row.y
			if brim:
				var curl := smoothstep(.18,.48,-x)
				y += .205*curl-.048*x-.055*smoothstep(.24,.47,x)
				x += .114*curl
			if pinch:
				y -= .046*exp(-x*x/.0012)*smoothstep(.11,.19,y)
			ring.append(Vector3(x,y,row.z*cos(a)))
		if not previous.is_empty():
			for i in 48:
				var j := (i+1)%48
				for v in [previous[i],ring[i],ring[j],previous[i],ring[j],previous[j]]:
					surface.add_vertex(v)
		previous = ring
	surface.index()
	surface.generate_normals()
	var piece := block(Vector3.UP*height,Vector3.ONE,tint,false)
	piece.mesh = surface.commit()

func dress(_profile: Resource):
	var strap := "252630"
	var steel := "323c42"
	var armor := "505c4e"
	var trim := "d39258"
	var skin := "e3ae7e"
	block(Vector3(0,1.115,0),Vector3(.74,.73,.37),"705a40",false)
	millinery([Vector3(0,-.211,0),Vector3(.16,-.21,.16),Vector3(.201,-.191,.201),
		Vector3(.214,-.145,.214),Vector3(.214,.17,.214),Vector3(.18,.21,.18),Vector3(0,.21,0)],1.687,skin)
	for side in [-1,1]:
		for arm in [false,true]:
			var joint := Node3D.new()
			joint.position = Vector3(side*(.563 if arm else .19),1.48 if arm else .74,0)
			add_child(joint)
			var part := block(Vector3(0,-.369,0),Vector3(.36,.736,.37),skin if arm else "493c33",false)
			part.reparent(joint,false)
			limbs.append(joint)
		var brow := block(Vector3(side*.063,1.724,.205),Vector3(.075,.017,.012),"150e0c",false)
		brow.rotation.z = side*.19
		brow.rotation.y = side*.3
		block(Vector3(side*.052,1.707,.21),Vector3(.016,.037,.012),"150e0c",false)
	for i in 6:
		var a := i*PI/10
		var smile := block(Vector3(.044+.045*sin(a),1.588-.04*cos(a),.211-.016*sin(a)),Vector3(.021,.014,.012),"150e0c",false)
		smile.rotation.z = a
	millinery([Vector3(0,-.01,0),Vector3(.485,-.01,.39),Vector3(.49,0,.395),
		Vector3(.484,.01,.39),Vector3(0,.01,0)],1.828,"60452f",true)
	millinery([Vector3(.254,0,.248),Vector3(.231,.085,.221),Vector3(.165,.18,.16),
		Vector3(.132,.201,.13),Vector3(0,.2,0)],1.83,"856446",false,true)
	millinery([Vector3(.258,0,.252),Vector3(.245,.048,.239)],1.838,"fff1cf")
	for i in range(-8,9):
		var angle := i*.36
		var stud := block(Vector3(.253*sin(angle),1.85,.248*cos(angle)),Vector3(.019,.016,.014),"503522",false)
		stud.rotation.y = angle
	register_outfit("res://assets/guard_guest_1337.glb","res://assets/guest_1337_milestone_lv.glb")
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

	blade.hide()
	guard.hide()

func animate(speed: float, delta: float):
	super.animate(speed,delta)
	blade.hide()
	guard.hide()
	shot_prop.hide()
	focus.hide()

func pose_attack(progress: float):
	if progress == 1.0:
		return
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
