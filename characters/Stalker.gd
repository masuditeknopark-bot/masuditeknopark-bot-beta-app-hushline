extends "res://characters/Traveler.gd"

# Each rigid body part is batched into a single vertex-coloured mesh.
const HIDE := Color("16171f")
const ARMOR := Color("22242c")
const BONE := Color("615950")
const PIT := Color("090911")
const EDGE := Color("38353c")
var builder := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

func begin():
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_smooth_group(-1)

func finish(parent: Node3D, label: String, lit := false):
	builder.generate_normals()
	builder.index()
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = builder.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .73
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if lit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission = Color("ff1904")
		mat.emission_energy_multiplier = 1.45
	part.material_override = mat
	parent.add_child(part)
	builder.clear()

func face(a: Vector3,b: Vector3,c: Vector3,tint: Color):
	var shade := rng.randf_range(.84,1.11)
	builder.set_color(Color(tint.r*shade,tint.g*shade,tint.b*shade))
	builder.add_vertex(a)
	builder.add_vertex(b)
	builder.add_vertex(c)

# Rows describe vertical position, half-width, depth and optional X/Z offset.
func shell(rows: Array, tint: Color, power := .58, count := 12):
	var last := PackedVector3Array()
	for row in rows:
		var ring := PackedVector3Array()
		var center := Vector3(row[3] if row.size()>3 else 0,row[0],row[4] if row.size()>4 else 0)
		for i in count:
			var theta := TAU*i/count
			var x := cos(theta)
			var z := sin(theta)
			ring.append(center+Vector3(signf(x)*pow(absf(x),power)*row[1],0,signf(z)*pow(absf(z),power)*row[2]))
		for i in count:
			var j := (i+1)%count
			if last.is_empty():
				face(center,ring[j],ring[i],tint)
			else:
				face(last[i],last[j],ring[i],tint)
				face(last[j],ring[j],ring[i],tint)
			if row == rows.back():
				face(center,ring[i],ring[j],tint)
		last = ring

func stone(pos: Vector3, size: Vector3, tint: Color):
	var rows := []
	for v in [Vector2(-.94,.43),Vector2(-.4,.92),Vector2(.22,1),Vector2(.82,.66),Vector2(1,.23)]:
		rows.append([pos.y+size.y*v.x,size.x*v.y,size.z*v.y,pos.x,pos.z])
	shell(rows,tint,.87,9)

func thorn(base: Vector3, bend: Vector3, tip: Vector3, radius: float, tint := EDGE):
	var rows := [[base.y,radius,radius,base.x,base.z],[bend.y,radius*.53,radius*.55,bend.x,bend.z],[tip.y,.001,.001,tip.x,tip.z]]
	if tip.y < base.y: rows.reverse()
	shell(rows,tint,.85,7)

func dress(_profile: Resource):
	rng.seed = 7502
	torso_pivot = Node3D.new()
	torso_pivot.name = "Spine"
	torso_pivot.position.y = .76
	add_child(torso_pivot)
	neck_pivot = Node3D.new()
	neck_pivot.name = "Neck"
	neck_pivot.position = Vector3(0,.85,.28)
	torso_pivot.add_child(neck_pivot)
	begin()
	shell([[-.07,.35,.21],[.03,.39,.245],[.16,.32,.18],[.27,.34,.23],[.49,.49,.29],[.71,.545,.32],[.84,.45,.29,0,-.05],[.97,.21,.14,0,-.1]],HIDE)
	shell([[.19,.34,.21],[.32,.44,.26],[.53,.55,.33],[.73,.545,.31],[.88,.34,.24,0,-.03]],ARMOR)
	for side in [-1,1]:
		thorn(Vector3(side*.34,.74,-.16),Vector3(side*.42,.95,-.22),Vector3(side*.51,1.09,-.19),.088)
	# A broken skull embedded in one shoulder and a split rib cage below it.
	stone(Vector3(.326,.76,.243),Vector3(.151,.154,.096),BONE)
	for side in [-1,1]:
		stone(Vector3(.326+side*.062,.763,.322),Vector3(.048,.054,.024),PIT)
	stone(Vector3(.326,.712,.337),Vector3(.019,.03,.01),PIT)
	for i in 5:
		stone(Vector3(.326+(i-2)*.031,.646+abs(i-2)*.009,.303),Vector3(.014,.038,.019),BONE)
	stone(Vector3(.22,.445,.306),Vector3(.155,.14,.042),PIT)
	for i in 10:
		var a := TAU*i/10
		stone(Vector3(.22+.152*cos(a),.441+.129*sin(a),.318),Vector3(.038,.04,.033),EDGE if i%3 else BONE)
	finish(torso_pivot,"Carapace")
	begin()
	for side in [-1,1]:
		for y in [.11,.178]:
			shell([[y,.096,.075,side*.292,.128],[y+.023,.107,.088,side*.292,.128]],Color.RED)
	finish(torso_pivot,"Fissures",true)
	begin()
	shell([[-.204,.177,.178],[-.157,.231,.21],[.128,.245,.222],[.19,.213,.19],[.212,.158,.148]],Color("101016"),.71,20)
	finish(neck_pivot,"Mask")
	begin()
	for side in [-1,1]:
		var arc := [Vector3(.024,-.134,.22),Vector3(.103,-.054,.222),Vector3(.173,.117,.198),Vector3(.16,-.009,.208),Vector3(.117,-.075,.22),Vector3(.12,-.111,.22),Vector3(.091,-.085,.222)]
		for i in arc.size(): arc[i].x *= side
		for i in range(1,arc.size()-1): face(arc[0],arc[i],arc[i+1],Color("ff2600"))
	finish(neck_pivot,"Embers",true)
	for side in [-1,1]:
		var hip := Node3D.new()
		hip.position = Vector3(.22*side,.78,0)
		add_child(hip)
		limbs.append(hip)
		begin()
		shell([[-.78,.207,.236,side*.065,.044],[-.713,.225,.25,side*.062,.04],[-.49,.211,.19,side*.044],[-.37,.174,.178,side*.018],[-.3,.2,.18],[.045,.198,.185]],HIDE,.35)
		shell([[-.469,.209,.196,side*.044],[-.41,.211,.194,side*.035],[-.35,.182,.184,side*.025]],ARMOR)
		if side < 0:
			stone(Vector3(-.095,-.554,.214),Vector3(.094,.099,.03),EDGE)
			stone(Vector3(-.093,-.54,.236),Vector3(.063,.064,.019),PIT)
		finish(hip,"Greave")
		var arm := Node3D.new()
		arm.position = Vector3(side*.562,.695,0)
		torso_pivot.add_child(arm)
		limbs.append(arm)
		begin()
		shell([[-.898,.146,.154,.099*side,.134],[-.754,.199,.185,.108*side,.091],[-.544,.183,.181,.103*side,.019],[-.409,.137,.154,.089*side,-.04],[-.175,.168,.182,.049*side,-.04],[.014,.166,.194],[.105,.114,.153]],HIDE)
		stone(Vector3(.098*side,-.651,.078),Vector3(.195,.246,.193),ARMOR)
		for i in 3:
			var y := -.27-.25*i
			var x: float = side*(.16+.032*i)
			thorn(Vector3(x,y,.02),Vector3(x+side*.115,y+.123,0),Vector3(x+side*.188,y+.315,-.083),.091)
			var dx: float = side*(.098+(i-1)*.113)
			thorn(Vector3(dx,-.824,.15),Vector3(dx+side*.013,-.982,.216),Vector3(dx-side*.055,-1.114+.037*abs(i-1),.307),.069)
		thorn(Vector3(-.027*side,-.755,.121),Vector3(-.101*side,-.83,.166),Vector3(-.068*side,-.954,.239),.062)
		for i in 3:
			stone(Vector3(side*(.012+i*.05),-.043-i*.089,.148),Vector3(.032,.055,.028),EDGE)
		finish(arm,"Talons")

func animate(speed: float,delta: float):
	super.animate(speed,delta)
	torso_pivot.rotation.x += .117
	neck_pivot.rotation.x -= .065
	for i in [1,3]:
		limbs[i].rotation.x *= .72

func pose_attack(progress: float):
	for i in [1,3]:
		limbs[i].rotation.x -= strike_weight(progress)*1.65
