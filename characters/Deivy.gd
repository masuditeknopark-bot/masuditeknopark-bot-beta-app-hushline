extends "res://characters/Traveler.gd"

const DARK := "23132e"
const WOOL := "d5a5b6"
const FACE := "ffedc5"
const SCARF := "511432"

func sew(parent: Node3D, at: Vector3, size: Vector3, color: String, tilt := 0.0):
	var part := block(at,size,color,false)
	part.reparent(parent,false)
	part.rotation.z = tilt
	return part

func dress(profile: Resource):
	var coat: String = profile.get_meta("coat")
	block(Vector3(0,1.07,0),Vector3(.65,.65,.37),coat,false)
	block(Vector3(0,1.07,.19),Vector3(.38,.63,.045),"c02242",false)
	for i in range(-2,3):
		block(Vector3(.058*i,1.06,.214),Vector3(.009,.54,.009),"a41c3d",false)
	block(Vector3(0,.805,0),Vector3(.714,.067,.453),DARK,false)
	block(Vector3(.215,.802,.244),Vector3(.118,.096,.061),"945565",false)
	block(Vector3(0,1.614,0),Vector3(.439,.414,.398),FACE,false)
	block(Vector3(0,1.513,.21),Vector3(.052,.014,.018),DARK,false)
	block(Vector3(0,1.813,.213),Vector3(.128,.019,.023),DARK,false)
	for side in [-1,1]:
		var eye := block(Vector3(.104*side,1.608,.196),Vector3.ONE,"0c0816",false)
		eye.mesh = SphereMesh.new()
		eye.scale = Vector3(.135,.14,.059)
		block(Vector3(.121*side,1.804,.221),Vector3(.22,.214,.04),DARK,false).rotation.z = -.1*side
		block(Vector3(.121*side,1.804,.245),Vector3(.187,.18,.018),"ffcf19" if side<0 else "ff25bb",false,true).rotation.z = -.1*side
		block(Vector3(side*.29,.635,-.126),Vector3(.2,.64,.235),coat,false).rotation.z = side*.29
		block(Vector3(side*.211,1.166,.218),Vector3(.095,.383,.089),WOOL,false).rotation.z = side*.16
		for arm in [false,true]:
			var joint := Node3D.new()
			joint.position = Vector3(side*(.51 if arm else .177),1.365 if arm else .76,0)
			add_child(joint)
			limbs.append(joint)
			if arm:
				sew(joint,Vector3(0,-.233,0),Vector3(.334,.476,.354),coat)
				sew(joint,Vector3(0,-.433,0),Vector3(.375,.106,.391),WOOL)
				sew(joint,Vector3(0,-.517,0),Vector3(.311,.1,.313),FACE)
				sew(joint,Vector3(0,-.618,0),Vector3(.34,.184,.362),DARK)
				sew(joint,Vector3(0,-.59,0),Vector3(.349,.035,.37),SCARF)
			else:
				sew(joint,Vector3(0,-.302,0),Vector3(.337,.604,.365),DARK)
				sew(joint,Vector3(0,-.338,0),Vector3(.346,.032,.374),SCARF)
				sew(joint,Vector3(0,-.64,.019),Vector3(.34,.24,.401),"8c2335")
				sew(joint,Vector3(0,-.64,.224),Vector3(.118,.175,.016),WOOL)
				for y in [-.602,-.678]:
					for angle in [-.52,.52]:
						sew(joint,Vector3(0,y,.236),Vector3(.087,.013,.008),DARK,angle)
	for i in 2:
		block(Vector3(0,1.365+.079*i,0),Vector3(.675,.112,.541),SCARF,false).rotation.z = .055 if i else -.06
	block(Vector3(.304,1.229,.279),Vector3(.133,.51,.112),SCARF,false).rotation.z = .16
	rig_survivor()

func pose_attack(pose: float):
	if pose>=4 and pose<=5:
		for i in [1,3]:
			limbs[i].rotation.x -= sin((pose-4)*PI)*1.64

static var halo: GradientTexture2D

static func add_glow(model: Node3D, color: Color):
	if not halo:
		halo = GradientTexture2D.new()
		halo.fill = GradientTexture2D.FILL_RADIAL
		halo.fill_from = Vector2(.5,.5)
		halo.fill_to = Vector2(1,.5)
		halo.gradient = Gradient.new()
		halo.gradient.offsets = PackedFloat32Array([0,.28,1])
		halo.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.44),Color(1,1,1,0)])
	var glow := Sprite3D.new()
	glow.texture = halo
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.pixel_size = .011
	glow.modulate = Color(color,.48)
	model.add_child(glow)

static func prop(kind: StringName) -> Node3D:
	var model := preload("res://scripts/Set.gd").new()
	if kind==&"spirit":
		for mesh_data in [[1.45,.44,.42],[.92,.51,.66],[.46,.31,.31]]:
			var orb := model.block(Vector3(0,mesh_data[0],0),Vector3.ONE,"a4fcff",false,true)
			orb.mesh = SphereMesh.new()
			orb.scale = Vector3(mesh_data[1],mesh_data[2],mesh_data[1])
		for side in [-1,1]:
			model.block(Vector3(.084*side,1.46,.209),Vector3(.051,.101,.02),DARK,false)
		return model
	var color := "b6ffff" if kind==&"lantern" else "f295ff"
	if kind==&"lighttorch":
		model.block(Vector3(0,-.59,0),Vector3(.085,1,.085),DARK,false)
		model.block(Vector3(0,-1.05,0),Vector3(.35,.09,.35),SCARF,false)
	add_glow(model,Color(color))
	model.block(Vector3.ZERO,Vector3(.222,.27,.222),color,false,true)
	for side in [-1,1]:
		model.block(Vector3(0,.15*side,0),Vector3(.276,.043,.276),DARK,false)
		model.block(Vector3(side*.069,.239,0),Vector3(.023,.129,.023),DARK,false)
		for z in [-1,1]:
			model.block(Vector3(.113*side,0,.113*z),Vector3(.023,.268,.023),DARK,false)
	model.block(Vector3(0,.303,0),Vector3(.16,.022,.023),DARK,false)
	model.block(Vector3(0,.189,0),Vector3(.186,.036,.186),"906184",false)
	return model
