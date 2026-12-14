extends "res://scripts/Set.gd"

const TITLE := "Glass House"
const SURVIVOR_SPAWN := Vector3(0,.05,12)
const HUNTER_SPAWN := Vector3(-4,.05,-12)
const PRACTICE_TARGETS := [
	Vector3(.85,.05,10.2), Vector3(-6,.05,4), Vector3(-10,.05,-5), Vector3(17,2.15,7)
]

const FRAME := "263e43"
const STONE := "526460"
const DECK := "624f42"
var glazing := StandardMaterial3D.new()

func _ready():
	glazing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glazing.albedo_color = Color(.37,.78,.79,.30)
	glazing.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	block(Vector3(0,-.15,0),Vector3(48,.3,44),"345247")
	for side in [-1,1]:
		block(Vector3(side*24,1.2,0),Vector3(.5,2.4,44),FRAME)
		block(Vector3(0,1.2,side*22),Vector3(48,2.4,.5),FRAME)
		block(Vector3(side*24,2.44,0),Vector3(.66,.09,44),"779995",false)
		block(Vector3(0,2.44,side*22),Vector3(48,.09,.66),"779995",false)

	pavilion(Vector3(-10,0,-5),Vector2(9,10),"PAVILIUN BARAT")
	pavilion(Vector3(11,0,-12),Vector2(10,8),"PAVILIUN UTARA")
	service_deck()
	build_yard()

func glass(center: Vector3,size: Vector3):
	var pane := block(center,size,"83bfc3")
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.material_override = glazing

func pavilion(origin: Vector3, size: Vector2, label: String):
	var half := size*.5
	var door := 2.7
	block(origin+Vector3(0,.01,0),Vector3(size.x,.02,size.y),"495f59",false)
	block(origin+Vector3(0,3.63,0),Vector3(size.x+.35,.22,size.y+.35),FRAME)
	block(origin+Vector3(0,3.76,0),Vector3(size.x*.51,.06,size.y*.77),"437379",false)
	for rung in [-.32,0,.32]:
		block(origin+Vector3(0,3.81,size.y*rung),Vector3(size.x*.54,.09,.14),STONE,false)
	for side in [-1,1]:
		var x: float = side*half.x
		block(origin+Vector3(x,.47,0),Vector3(.24,.94,size.y),STONE)
		glass(origin+Vector3(x,2.07,0),Vector3(.14,2.25,size.y))
		for z in [-half.y,0,half.y]:
			block(origin+Vector3(x,1.8,z),Vector3(.23,3.57,.21),FRAME,false)
		var width := (size.x-door)*.5
		for edge in [-1,1]:
			var shift: float = edge*(door+width)*.5
			block(origin+Vector3(shift,.47,side*half.y),Vector3(width,.94,.24),STONE)
			glass(origin+Vector3(shift,2.07,side*half.y),Vector3(width,2.25,.14))
			block(origin+Vector3(edge*door*.5,1.69,side*half.y),Vector3(.17,3.37,.2),FRAME,false)
		block(origin+Vector3(0,3.36,side*half.y),Vector3(door,.17,.22),"79c6be",false,true)
		block(origin+Vector3(0,2.95,side*half.y),Vector3(door,.075,.2),FRAME,false)
	signboard(origin+Vector3(0,3.12,half.y+.15),label)
	for side in [-1,1]:
		planter(origin+Vector3(side*(half.x-1.45),0,0),Vector2(1.45,3.7))
	block(origin+Vector3(0,3.42,0),Vector3(.08,.06,size.y*.65),"b3e4cd",false,true)
	lamp(origin+Vector3(0,2.75,0),"80cdb0",8.5)

func service_deck():
	const X := 17.0
	const TOP := 2.1
	block(Vector3(X,TOP*.5,7),Vector3(7,TOP,12),DECK)
	block(Vector3(X,TOP+.018,7),Vector3(7,.035,11.95),"92715a",false)
	for z in [1.3,4.0,6.7,9.4,12.7]:
		block(Vector3(X,TOP+.04,z),Vector3(6.6,.03,.065),"a88969",false)
	for edge in [-1,1]:
		var x: float = X+edge*3.38
		glass(Vector3(x,TOP+.53,7),Vector3(.15,1.08,11.9))
		block(Vector3(x,TOP+1.08,7),Vector3(.25,.08,12),FRAME,false)
		for z in [1.1,5,9,12.9]:
			block(Vector3(x,TOP+.5,z),Vector3(.2,1.15,.2),FRAME,false)
	walk_ramp(X,18,13,TOP)
	walk_ramp(X,-4,1,TOP)
	beacon(Vector3(20.15,TOP,7),"ffb466")
	cover(Vector3(6,0,-3),true)
	cover(Vector3(7,0,8),false)

func walk_ramp(x: float, start_z: float, end_z: float, rise: float):
	var angle := -atan(rise/(end_z-start_z))
	var rotation := Basis(Vector3.RIGHT,angle)
	var center := Vector3(x,rise*.5,(start_z+end_z)*.5)
	var length := Vector2(end_z-start_z,rise).length()
	var slab := block(center-rotation.y*.15,Vector3(7,.3,length),"774d3c")
	slab.rotation.x = angle
	for i in 10:
		var z := (i-4.5)*length*.1
		var rung := block(center+rotation*Vector3(0,.016,z),Vector3(6.5,.026,.075),"aa8261",false)
		rung.rotation.x = angle

func cover(origin: Vector3, mirrored: bool):
	var direction := -1.0 if mirrored else 1.0
	block(origin+Vector3(0,.82,0),Vector3(4.8,1.64,.46),STONE)
	block(origin+Vector3(direction*2.17,.82,1.4),Vector3(.46,1.64,2.36),STONE)
	block(origin+Vector3(0,1.666,0),Vector3(4.55,.024,.38),"809890",false)

func planter(origin: Vector3, size: Vector2):
	block(origin+Vector3(0,.31,0),Vector3(size.x,.62,size.y),DECK)
	block(origin+Vector3(0,.68,0),Vector3(size.x*.84,.18,size.y*.91),"415d47",false)
	for offset in [-.3,0,.3]:
		block(origin+Vector3(0,.85,size.y*offset),Vector3(size.x*.58,.32,.45),"567864",false).rotation.y = offset*2

func beacon(origin: Vector3, tint: String):
	block(origin+Vector3.UP*.38,Vector3(.28,.76,.28),FRAME,false)
	block(origin+Vector3.UP*.82,Vector3(.31,.15,.31),tint,false,true)
	lamp(origin+Vector3.UP*1.05,tint,4.1)

func build_yard():
	for z in range(-20,22,2):
		block(Vector3(0,.012,z),Vector3(3.2,.024,1.91),"486157" if z%4==0 else "42594f",false)
	for point in [Vector3(-12,0,10),Vector3(-16,0,7),Vector3(4,0,16),Vector3(18,0,-16),Vector3(5,0,-17)]:
		tree(point)
	for x in [-22,-18,-15,-11,-8,-3,3,7,12,16,21,25]:
		tree(Vector3(x,0,-25-absf(sin(x))*2.5),1.4+absf(cos(x))*.4,false)
	for z in [-19,-13,-8,-2,3,9,15,21]:
		tree(Vector3(-26,0,z),1.35+absf(cos(z))*.55,false)
	for point in [Vector3(-10,0,17),Vector3(5,0,4),Vector3(-20,0,-1),Vector3(17,0,-17)]:
		supply_crate(point)
	cover(Vector3(-12,0,14),false)
	cover(Vector3(-17,0,-14),true)
	planter(Vector3(-6,0,7),Vector2(2.1,2.5))
	planter(Vector3(7,0,17),Vector2(2.6,2.8))
	planter(Vector3(-7,0,-16),Vector2(3.6,1.3))
	beacon(Vector3(-3,0,13),"ffad64")
	beacon(Vector3(3,0,-18),"7bcfc5")
	beacon(Vector3(-17,0,-8),"7bcfc5")
	var gate := block(Vector3(0,3.1,20.5),Vector3(6.5,.7,.32),FRAME,false)
	gate.rotation.y = PI
	var sign := Label3D.new()
	sign.text = "G L A S S   H O U S E"
	sign.position = Vector3(0,3.12,20.31)
	sign.rotation.y = PI
	sign.pixel_size = .012
	sign.modulate = Color("a2e2d3")
	add_child(sign)

func supply_crate(origin: Vector3):
	block(origin+Vector3.UP*.5,Vector3(1.45,1,1.1),"7f6347")
	block(origin+Vector3.UP*1.015,Vector3(1.53,.045,1.15),"a78a61",false)
	for x in [-.5,.5]:
		block(origin+Vector3(x,.53,.56),Vector3(.13,.96,.045),"414749",false)
	block(origin+Vector3(0,.72,.58),Vector3(.25,.095,.02),"dfb073",false)

func tree(origin: Vector3, height_scale := 1.0, solid := true):
	block(origin+Vector3.UP*height_scale,Vector3(.4,2*height_scale,.4),"4d443a",solid)
	for i in 3:
		var crown := MeshInstance3D.new()
		var shape := CylinderMesh.new()
		shape.radial_segments = 6
		shape.rings = 0
		shape.top_radius = .18
		shape.bottom_radius = 1.36-i*.24
		shape.height = 1.48
		crown.mesh = shape
		if not materials.has("pine"):
			var foliage := StandardMaterial3D.new()
			foliage.albedo_color = Color("29493d")
			foliage.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
			materials["pine"] = foliage
		crown.material_override = materials["pine"]
		crown.position = origin+Vector3.UP*((2.0+i*.76)*height_scale)
		crown.scale = Vector3.ONE*height_scale
		crown.rotation.y = i*.38
		add_child(crown)
