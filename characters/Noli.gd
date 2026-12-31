extends "res://characters/Traveler.gd"

var rig := Node3D.new()

var star_crown := Node3D.new()
var pool: MeshInstance3D
var orb: MeshInstance3D
var halo: MeshInstance3D
var clock := 0.0
var run := 0.0
var arm_rest := Vector3.ZERO
var lean := 0.0
var twist := 0.0
var left_rest := Vector3.ZERO
var orb_rest := Vector3.ZERO

func dress(_profile: Resource):
	add_child(rig)
	var model = preload("res://assets/milestone_4_noli.glb").instantiate()
	rig.add_child(model)
	model.transform = Transform3D(Basis(Vector3.UP,PI/2).scaled(Vector3.ONE*34),Vector3.UP*1.035)*model.transform
	# Bind the robe and glow meshes to the same pivots as their limbs.
	for spec in [
		[Vector3(.18,.69,0),["LeftLeg1","LegRobel1"]],
		[Vector3(.51,1.31,0),["LeftArm1","LeftArmglow1","LeftCloak1"]],
		[Vector3(-.18,.69,0),["RightLeg1","LegRober1"]],
		[Vector3(-.51,1.31,0),["RightArm1","RightCloak1","Tentaclebase1"]]
	]:
		var joint := Node3D.new()
		rig.add_child(joint)
		joint.position = spec[0]
		limbs.append(joint)
		for part_name in spec[1]:
			var part := model.find_child(part_name,true,false) as Node3D
			bind_piece(part,joint)

	# The separate crown is centered at the FBX origin.
	add_child(star_crown)
	for part_name in ["Voidstarcrown1","Crownglow1"]:
		var part := model.find_child(part_name,true,false) as Node3D
		bind_piece(part,star_crown)
		part.position.y -= 1.14
	star_crown.scale = Vector3.ONE*.29
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		if "glow" in mesh.name:
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color("ffb0ff")
			mesh.material_override = mat
	pool = effect(0,2.47)
	pool.rotation.x = -PI/2
	pool.position.y = .032
	orb = effect(1,.9)
	halo = effect(2,2.2)
	animate(0,0)

func bind_piece(piece: Node3D, joint: Node3D):
	var rest := piece.transform
	var ancestor := piece.get_parent()
	while ancestor != rig:
		rest = ancestor.transform*rest
		ancestor = ancestor.get_parent()
	for child in piece.get_children():
		child.owner = null
	piece.owner = null
	piece.reparent(joint,false)
	piece.transform = joint.transform.affine_inverse()*rest

func effect(kind: int, width: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*width
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/noli_void.gdshader")
	mat.set_shader_parameter("kind",kind)
	quad.material = mat
	part.mesh = quad
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

func animate(speed: float, delta: float):
	clock += delta
	var blend := 1.-exp(-10.*delta)
	gait_mix = lerpf(gait_mix,smoothstep(.1,3.7,speed),blend)
	run = lerpf(run,smoothstep(4.,10.,speed),blend)
	phase += delta*(4.6+run*3.6)
	var bob := sin(clock*2.55)
	var sway := sin(phase)*gait_mix
	var hover := 1.-gait_mix
	lean = .035+.22*gait_mix+.36*run+.035*sway
	twist = -.14*hover+.085*sway
	rig.rotation = Vector3(lean,twist,.038*bob-.085*run)
	# Rotate around the waist so the head leads while the boots trail behind.
	rig.position = Vector3(0,.19+.065*bob+.05*sway+.035*run,-sin(lean))
	limbs[2].position.y = .69+.095*hover
	limbs[0].rotation = Vector3(-.22*hover+.38*sway+.29*run,0,.29+.11*run)
	limbs[2].rotation = Vector3(-1.12*hover-.38*sway+.35*run+.07*bob,0,-.36)
	left_rest = Vector3(.7+.27*gait_mix-.11*sway,0,.12+.19*run)
	limbs[1].rotation = left_rest
	arm_rest = Vector3(-1.82-.1*bob+.33*gait_mix-.45*run,0,-.06)
	limbs[3].rotation = arm_rest
	halo.position = Vector3(0,1.36+.05*bob,-.42)
	halo.rotation.z = clock*.12
	halo.mesh.material.set_shader_parameter("charge",run)
	pool.position.z = -.22*run
	pool.scale.y = 1.+.55*run
	orb_rest = Vector3(-.51-.12*gait_mix,1.895+.09*bob+.09*run,.66-.33*run)
	move_orb(orb_rest,0.)
	for fx in [pool,orb,halo]:
		fx.mesh.material.set_shader_parameter("clock",clock)

func move_orb(at: Vector3, power: float):
	orb.position = at
	star_crown.position = at-Vector3.UP*.15-Vector3.BACK*.05
	star_crown.rotation = Vector3(.15*sin(clock),clock,.14)
	orb.mesh.material.set_shader_parameter("charge",power)

func pose_attack(progress: float):
	var stroke := strike_weight(progress)
	rig.rotation.y = twist-.52*stroke
	rig.rotation.x = lean+.32*stroke
	rig.position.z = -sin(rig.rotation.x)
	limbs[3].rotation = arm_rest+Vector3(.42,0,.24)*stroke
	move_orb(orb_rest.lerp(Vector3(-.31,1.24,1.2),stroke),stroke)

func pose_skill(slot: int, weight: float):
	limbs[1].rotation = left_rest
	limbs[3].rotation = arm_rest
	rig.rotation.x = lean
	rig.rotation.y = twist
	match slot:
		1:
			limbs[1].rotation.x = lerpf(limbs[1].rotation.x,-2.9,weight)
			rig.rotation.x = lerpf(lean,-.18,weight)
			move_orb(orb_rest.lerp(Vector3(0,2.37,.2),weight),weight)
		2:
			limbs[3].rotation.x -= .94*weight
			rig.rotation.y += .55*weight
			move_orb(orb_rest.lerp(Vector3(-.18,2.32,.26),weight),weight)
		3:
			limbs[1].rotation.x -= 1.65*weight
			limbs[3].rotation.x += .58*weight
			move_orb(orb_rest.lerp(Vector3(0,1.15,.86),weight),weight)
		4:
			halo.mesh.material.set_shader_parameter("charge",maxf(run,weight))
			rig.rotation.x = lerpf(lean,1.1,weight)
			limbs[1].rotation.x = lerpf(left_rest.x,1.2,weight)
			limbs[3].rotation.x = lerpf(arm_rest.x,-2.55,weight)
			move_orb(orb_rest.lerp(Vector3(-.4,1.22,1.24),weight),weight)
		5:
			rig.rotation.x += .32*weight
			limbs[3].rotation.x = lerpf(arm_rest.x,-1.18,weight)
			move_orb(orb_rest.lerp(Vector3(-.05,.9,1.24),weight),weight)
	rig.position.z = -sin(rig.rotation.x)
