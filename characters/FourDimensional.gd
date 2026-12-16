extends "res://characters/Traveler.gd"

const MeshBuilder := preload("res://characters/DemonMesh.gd")
const DARK := Color("230d33")
const VIOLET := Color("50165b")
const PINK := Color("f12794")
const GOLD := Color("efcb3a")
const LIME := Color("b8d840")
const LIGHT := Color("fff297")

static var meshes: Dictionary = {}

func dress(_profile: Resource):
	part("Cage",Vector3.ZERO,cage)
	part("Crown",Vector3(0,1.65,0),crown)
	for side in [-1,1]:
		var suffix := "Left" if side < 0 else "Right"
		limbs.append(part("Boot"+suffix,Vector3(.17*side,.76,0),boot.bind(side)))
		limbs.append(part("Arm"+suffix,Vector3(.48*side,1.32,0),arm.bind(side)))
	animate(0,0)

func part(key: String, offset: Vector3, build: Callable) -> MeshInstance3D:
	if not meshes.has(key):
		var builder := MeshBuilder.new()
		build.call(builder)
		meshes[key] = builder.finish()
	var node := MeshInstance3D.new()
	node.name = key
	node.position = offset
	node.mesh = meshes[key]
	add_child(node)
	return node

func pose_attack(progress: float):
	var stroke := sin(clampf(progress,0,1)*PI)
	limbs[3].rotation.x -= stroke*1.85
	limbs[3].rotation.z = .17+stroke*.58

func cage(b: MeshBuilder):
	b.plate(Vector3(0,1.07,0),Vector3(.58,.63,.32),DARK,VIOLET)
	for face in [-1,1]:
		var z: float = face*.196
		for side in [-1,1]:
			b.plate(Vector3(.28*side,1.07,z),Vector3(.054,.60,.058),GOLD,LIGHT)
		for y in [.79,1.35]:
			b.plate(Vector3(0,y,z),Vector3(.65,.066,.075),GOLD,LIGHT)
		var frame := Transform3D(Basis.from_scale(Vector3(.055,.045,1)),Vector3(0,1.1,z))
		for offset in [0,2,4]:
			b.stroke(frame,[1,2+offset,5,4+offset,9,2+offset],1.08,PINK,.004*face)
			b.stroke(frame,[1,2+offset,5,4+offset,9,2+offset],.23,LIGHT,.006*face)
	for side in [-1,1]:
		crystal(b,Vector3(.25*side,.94,-.19),Vector3(.55*side,.55,-.22),.12,GOLD)
	crystal(b,Vector3(.04,1.22,-.27),Vector3(-.57,2.02,-.35),.195,GOLD)
	crystal(b,Vector3(.12,1.1,-.24),Vector3(.47,1.61,-.3),.11,PINK)

func crown(b: MeshBuilder):
	b.plate(Vector3.ZERO,Vector3(.48,.46,.41),DARK,VIOLET)
	b.plate(Vector3(0,.206,0),Vector3(.53,.09,.45),GOLD,LIGHT)
	for i in 3:
		var width := .27-.055*i
		b.plate(Vector3(0,.28+.111*i,.045),Vector3(width,.108,.17),LIME,LIGHT)
	for side in [-1,1]:
		crystal(b,Vector3(.22*side,.09,.005),Vector3(.32*side,.52,-.051),.07,GOLD)
		crystal(b,Vector3(.185*side,-.13,.04),Vector3(.355*side,-.02,.235),.074,GOLD)
	var frame := Transform3D(Basis.from_scale(Vector3(.028,.022,1)),Vector3(0,-.04,.213))
	b.stroke(frame,[1,9,9,1],1.1,PINK,0)
	b.stroke(frame,[1,1,9,9],1.1,PINK,0)
	b.quad(Vector3(0,.095,.218),Vector3(.072,.007,.218),
		Vector3(0,-.08,.218),Vector3(-.072,.007,.218),LIGHT)

func arm(b: MeshBuilder, side: int):
	b.plate(Vector3(0,-.31,0),Vector3(.31,.68,.345),DARK,PINK)
	b.plate(Vector3(0,-.047,0),Vector3(.39,.22,.43),VIOLET,PINK)
	b.plate(Vector3(0,-.53,.015),Vector3(.35,.19,.376),VIOLET,PINK)
	crystal(b,Vector3(.094*side,-.055,0),Vector3(.39*side,.215,-.029),.141,GOLD)
	crystal(b,Vector3(.11*side,-.11,-.1),Vector3(.28*side,.14,-.25),.098,PINK)
	var frame := Transform3D(Basis.from_scale(Vector3(.027,.032,1)),Vector3(0,-.28,.176))
	b.stroke(frame,[0,1,3,4,7,4,9,7,6,10],1.0,PINK,0)
	b.stroke(frame,[2,1,2,3,6,5,7,7,5,8,4,7],.65,PINK,.002)
	if side == 1:
		var grip := Vector3(.04,-.63,.12)
		var tip := Vector3(1.04,-1.24,.26)
		crystal(b,grip,grip+Vector3(.26,-.01,.27),.105,PINK)
		for i in 4:
			var start := grip.lerp(tip,i*.216)
			var end := grip.lerp(tip,(i+1)*.25)
			crystal(b,start,end,.13-.014*i,GOLD)
			crystal(b,start.lerp(end,.42),start+Vector3(.07,.15,-.042),.07,PINK)

func boot(b: MeshBuilder, side: int):
	b.plate(Vector3(0,-.37,0),Vector3(.31,.72,.36),DARK,VIOLET)
	for y in [-.16,-.39,-.62]:
		b.plate(Vector3(0,y,.027),Vector3(.317,.175,.376),VIOLET,PINK)
		var frame := Transform3D(Basis.from_scale(Vector3(.026,.014,1)),Vector3(0,y,.218))
		b.stroke(frame,[0,5,4,3,8,8,10,6],1.12,PINK,0)
	crystal(b,Vector3(.12*side,-.12,0),Vector3(.29*side,-.31,-.028),.084,GOLD)

func crystal(b: MeshBuilder, start: Vector3, tip: Vector3, width: float, color: Color):
	var axis := start.direction_to(tip)
	var across := axis.cross(Vector3.BACK).normalized()*width
	var depth := axis.cross(across).normalized()*width*.55
	var ridge := start.lerp(tip,.34)
	var ring := [ridge+across,ridge+depth,ridge-across,ridge-depth]
	var facets := [color.lightened(.31),color,color.darkened(.26),color.darkened(.11)]
	for i in ring.size():
		var next := (i+1)%ring.size()
		b.tri(start,ring[next],ring[i],facets[i])
		b.tri(tip,ring[i],ring[next],facets[i])
