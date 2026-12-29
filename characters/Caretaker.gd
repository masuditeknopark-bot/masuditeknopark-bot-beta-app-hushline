extends "res://characters/Traveler.gd"

const IVORY := "eef3da"
const SKIN := "f0d8a6"
const INK := "171715"

var outline := ShaderMaterial.new()

func outline_part(part: MeshInstance3D):
	# Avoid changing shared materials on badges and face details.
	var material := part.material_override.duplicate() as StandardMaterial3D
	material.next_pass = outline
	part.material_override = material

func piece(parent: Node3D, at: Vector3, size: Vector3, tint: String):
	var part := block(at,size,tint,false)
	outline_part(part)
	if parent != self:
		part.reparent(parent,false)

# Only the cap has a curved brim.
func cap(at: Vector3, size: Vector3, tint: String, flare: float, arch: float):
	var part := block(at,Vector3.ONE,tint,false)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 24
	var bevel := minf(.009,size.y*.22)
	for ring in 4:
		var top := ring >= 2
		var inset := bevel if ring in [0,3] else 0.0
		var half := size*.5
		var y := (half.y-bevel+inset)*(1 if top else -1)
		for i in N:
			var a := TAU*i/N
			var x := signf(cos(a))*pow(absf(cos(a)),.46)
			var z := signf(sin(a))*pow(absf(sin(a)),.46)
			surface.add_vertex(Vector3(x*(half.x-inset+flare*y/size.y),y-arch*x*x,z*(half.z-inset)))
	for i in N:
		var j := (i+1)%N
		for row in 3:
			for k in [i,j,i+N,j,j+N,i+N]:
				surface.add_index(row*N+k)
		if i>0 and j>0:
			for k in [0,j,i,3*N,3*N+i,3*N+j]:
				surface.add_index(k)
	surface.generate_normals()
	part.mesh = surface.commit()
	outline_part(part)

func cross_mark(parent: Node3D, at: Vector3, width: float, tint: String):
	for size in [Vector3(width,width*.28,.012),Vector3(width*.28,width,.014)]:
		var bar := block(at,size,tint,false)
		if parent != self:
			bar.reparent(parent,false)

func dress(profile: Resource):
	outline.shader = preload("res://assets/caretaker_edge.gdshader")
	var mint: String = profile.get_meta("coat")
	piece(self,Vector3(0,1.08,0),Vector3(.70,.616,.35),IVORY)
	piece(self,Vector3(0,.786,0),Vector3(.704,.058,.357),mint)
	piece(self,Vector3(0,1.399,0),Vector3(.46,.085,.35),IVORY)
	block(Vector3(.071,1.087,.177),Vector3(.008,.645,.009),"89987b",false)
	for i in 6:
		var stud := block(Vector3(.035,1.395-i*.109,.183),Vector3.ONE,"71765e",false)
		stud.mesh = SphereMesh.new()
		stud.scale = Vector3(.032,.016,.016)
	block(Vector3(-.175,1.253,.179),Vector3(.132,.078,.014),mint,false)
	block(Vector3(-.175,1.253,.188),Vector3(.108,.055,.008),"fffcf0",false)
	piece(self,Vector3(0,1.571,0),Vector3(.422,.357,.375),SKIN)
	block(Vector3(0,1.465,.189),Vector3(.118,.013,.01),INK,false)
	cap(Vector3(0,1.858,0),Vector3(.625,.258,.414),IVORY,.16,-.035)
	cross_mark(self,Vector3(0,1.858,.211),.164,mint)
	for side in [-1,1]:
		block(Vector3(.079*side,1.556,.191),Vector3(.098,.016,.012),INK,false).rotation.z = side*.22
		var leg := Node3D.new()
		leg.position = Vector3(.184*side,.76,0)
		add_child(leg)
		limbs.append(leg)
		piece(leg,Vector3(0,-.245,0),Vector3(.34,.54,.35),"534334")
		piece(leg,Vector3(0,-.606,.031),Vector3(.344,.31,.395),INK)
		var arm := Node3D.new()
		arm.position = Vector3(.532*side,1.388,0)
		add_child(arm)
		limbs.append(arm)
		piece(arm,Vector3(0,-.257,0),Vector3(.35,.514,.35),IVORY)
		piece(arm,Vector3(0,-.544,0),Vector3(.354,.062,.354),mint)
		piece(arm,Vector3(0,-.62,0),Vector3(.35,.09,.35),SKIN)
		var patch := Node3D.new()
		arm.add_child(patch)
		patch.position = Vector3(.181*side,-.137,0)
		patch.rotation.y = side*PI/2

		for i in 2:
			var disk := block(Vector3(0,0,i*.006),Vector3.ONE,mint if i==0 else IVORY,false)
			disk.reparent(patch,false)
			disk.mesh = CylinderMesh.new()
			disk.rotation.x = PI/2
			var diameter := .137-i*.022
			disk.scale = Vector3(diameter,.008,diameter)
		cross_mark(patch,Vector3(0,0,.017),.081,mint)
	rig_survivor()
	register_outfit("res://assets/elliot.glb","res://assets/dued1_skin.glb","res://assets/monster_elliot.glb")

	setup_gear()

var turn := Node3D.new()
var sword := Node3D.new()
var bottle: Node3D
var scanner := Node3D.new()
var sweep: MeshInstance3D

func setup_gear():
	add_child(turn)
	for part in [torso_pivot,limbs[0],limbs[2]]:
		part.reparent(turn,false)
	torso_pivot.add_child(sword)
	piece(sword,Vector3.ZERO,Vector3(.053,.35,.055),"19262b")
	for i in 5:
		piece(sword,Vector3(0,i*.058-.135,0),Vector3(.057,.018,.059),"129579")
	piece(sword,Vector3(0,.18,0),Vector3(.18,.032,.13),"d8a94e")
	piece(sword,Vector3(0,.71,0),Vector3(.077,1.05,.035),"94b4c4")
	piece(sword,Vector3(.036,.71,0),Vector3(.016,1.05,.039),"efffff")
	var point := block(Vector3(.017,1.27,0),Vector3(.047,.11,.035),"efffff",false)
	point.reparent(sword,false)
	point.rotation.z = -.32
	bottle = preload("res://scripts/SurvivorEffects.gd").build(&"elixir")
	limbs[3].add_child(bottle)
	bottle.position = Vector3(0,-.72,.21)
	limbs[1].add_child(scanner)
	scanner.position = Vector3(0,-.67,.19)
	piece(scanner,Vector3.ZERO,Vector3(.29,.2,.048),"183038")
	piece(scanner,Vector3(0,0,.025),Vector3(.25,.16,.012),"00645d")
	sweep = block(Vector3(0,0,.034),Vector3(.23,.012,.009),"62ffcf",false,true)
	sweep.reparent(scanner,false)
	pose_attack(1.0)

func pose_attack(pose: float):
	var slicing := pose>=8 and pose<=9
	var rest := Transform3D(Basis(Vector3.BACK,2.38),Vector3(.44,.73,-.28))
	turn.rotation.y = 0
	bottle.visible = pose>=4 and pose<4.7
	scanner.visible = pose>=6 and pose<=7
	if not slicing:
		sword.position = Vector3(.44,.73,-.28)
		sword.rotation = Vector3(0,0,2.38)
	if pose>=4 and pose<=5:
		var t := pose-4
		var lift := smoothstep(0,.2,t)*(1-smoothstep(.7,1,t))
		var raise := lift*(1.45+.87*smoothstep(.22,.55,t)-1.34*smoothstep(.55,.7,t))
		limbs[3].rotation = Vector3(-raise,0,.18*lift)
		bottle.rotation.x = raise
		torso_pivot.rotation.y += .32*lift*sin(t*TAU)
	elif scanner.visible:
		var t := pose-6
		var lift := smoothstep(0,.1,t)*(1-smoothstep(.88,1,t))
		limbs[1].rotation = Vector3(-1.55*lift,0,.48*lift)
		scanner.rotation.x = 1.55*lift
		sweep.position.y = .064*sin(t*TAU*4)
		neck_pivot.rotation.y += .68*lift*sin(t*TAU)
	elif slicing:
		var t := pose-8
		var reach := smoothstep(0,.34,t)*(1-smoothstep(.87,1,t))
		var angle := 1.34*reach
		limbs[3].rotation = Vector3(0,0,angle)
		var grip := Transform3D(Basis(Vector3.BACK,-angle-lerpf(.45,PI/2,reach)),Vector3(0,-.68,.06))
		var draw := smoothstep(0,.24,t)*(1-smoothstep(.9,1,t))
		sword.transform = rest.interpolate_with(limbs[3].transform*grip,draw)
		turn.rotation.y = deg_to_rad(350)*smoothstep(.49,.97,t)
