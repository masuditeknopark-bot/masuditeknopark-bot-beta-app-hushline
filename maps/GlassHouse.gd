extends "res://scripts/Set.gd"

const TITLE := "Glass House"
const SIZE := Vector2(352,300)

func footprint() -> Vector2:
	return SIZE

const MULTIPLAYER_SPAWNS := [
	Vector3(-29,.05,10), Vector3(31,.05,20), Vector3(-9,.05,26), Vector3(25,.05,-22)
]
const PUBLIC_EXTRA_SPAWNS := [
	Vector3(-49,.05,-22), Vector3(55,.05,10), Vector3(-9,.05,36),
	Vector3(0,.05,40), Vector3(48,2.15,32)
]
const SURVIVOR_SPAWN := Vector3(0,.05,12)
const HUNTER_SPAWN := Vector3(0,.05,-56)
const SOLO_ALLY_SPAWNS := [
	Vector3(-10,.05,15), Vector3(10,.05,14), Vector3(-9,.05,26)
]
const PRACTICE_TARGETS := [
	Vector3(.85,.05,10.2), Vector3(-6,.05,4), Vector3(-10,.05,-5), Vector3(17,2.15,7)
]

const FRAME := "263e43"
const STONE := "526460"
const DECK := "624f42"
var ultra := false
var wet_floor: StandardMaterial3D
var glazing := StandardMaterial3D.new()

func _ready():
	ultra = get_viewport().get_meta("ultra_graphics",false)
	if ultra:
		wet_floor = StandardMaterial3D.new()
		wet_floor.albedo_color = Color("43635d")
		wet_floor.metallic = .32
		wet_floor.roughness = .27
	glazing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glazing.albedo_color = Color(.37,.78,.79,.30)
	glazing.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var extent := footprint()
	var ground := block(Vector3(0,-.15,0),Vector3(extent.x,.3,extent.y),"345247")
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://assets/ground_studs.gdshader")
	surface.set_shader_parameter("ground_tint",(ground.material_override as StandardMaterial3D).albedo_color)
	ground.material_override = surface
	for side in [-1,1]:
		block(Vector3(side*extent.x*.5,1.2,0),Vector3(.5,2.4,extent.y),FRAME)
		block(Vector3(0,1.2,side*extent.y*.5),Vector3(extent.x,2.4,.5),FRAME)
		block(Vector3(side*extent.x*.5,2.44,0),Vector3(.66,.09,extent.y),"779995",false)
		block(Vector3(0,2.44,side*extent.y*.5),Vector3(extent.x,.09,.66),"779995",false)

	build_layout()
	for point in preload("res://gameplay/RelayObjectives.gd").POINTS:
		block(point+Vector3.UP*.48,Vector3(.75,.96,.55),"2f4249")
		block(point+Vector3.UP*.99,Vector3(.78,.1,.59),"6ae5ff",false,true)
		signboard(point+Vector3.UP*1.45,"RELAI")
		lamp(point+Vector3.UP*1.1,"6ae5ff",4.5)
	if DisplayServer.get_name() != "headless":
		preload("res://maps/GroundLighting.gd").bake(self,ground,extent)
		preload("res://maps/StaticBatches.gd").build(self)

func build_layout():
	pavilion(Vector3(-10,0,-5),Vector2(9,10),"PAVILIUN BARAT")
	pavilion(Vector3(11,0,-12),Vector2(10,8),"PAVILIUN UTARA")
	service_deck()
	build_yard()
	build_annexes()
	build_outer_grounds()
	build_pump_yard()
	build_estate()
	build_light_towers()

func glass(center: Vector3,size: Vector3):
	var pane := block(center,size,"83bfc3")
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.material_override = glazing

func pavilion(origin: Vector3, size: Vector2, label: String):
	var half := size*.5
	var door := 2.7
	var floor_tile := block(origin+Vector3(0,.01,0),Vector3(size.x,.02,size.y),"495f59",false)
	if ultra:
		floor_tile.material_override = wet_floor
		var probe := ReflectionProbe.new()
		probe.max_distance = 18.0
		probe.size = Vector3(size.x+1.0,5.0,size.y+1.0)
		probe.position = origin+Vector3.UP*1.6
		probe.box_projection = true
		probe.intensity = .65
		add_child(probe)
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
	var ceiling_light := lamp(origin+Vector3(0,2.75,0),"80cdb0",8.5)
	ceiling_light.distance_fade_enabled = true
	ceiling_light.distance_fade_begin = 26
	ceiling_light.distance_fade_length = 10
	ceiling_light.distance_fade_shadow = 15
	ceiling_light.shadow_enabled = ultra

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
	# Close the taper below the ramp so crouching cannot wedge a capsule underneath.
	var fill := StaticBody3D.new()
	fill.position.x = x
	var collider := CollisionShape3D.new()
	var wedge := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for side in [-3.5,3.5]:
		points.append(Vector3(side,0,start_z))
		points.append(Vector3(side,0,end_z))
		points.append(Vector3(side,rise-.12,end_z))
	wedge.points = points
	collider.shape = wedge
	fill.add_child(collider)
	add_child(fill)
	# Visible rails keep pathfinding and the capsule on the sloped surface.
	# Without these, the bottom side can look like a climbable step.
	for edge in [-1,1]:
		var offset := Vector3(3.36*edge,0,0)
		var rail := block(center+offset+Vector3.UP*.38,Vector3(.16,.8,length),FRAME)
		rail.rotation.x = angle
		var top := block(center+offset+Vector3.UP*.82,Vector3(.2,.06,length),"76b3aa",false)
		top.rotation.x = angle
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

func build_annexes():
	# Gravel avenues connect the old pavilions to each landmark.
	avenue(Vector3(0,.014,-32),Vector3(3.2,.026,24))
	avenue(Vector3(0,.014,32),Vector3(3.2,.026,24))
	avenue(Vector3(-30.6,.014,20),Vector3(58.2,.026,3.2))
	avenue(Vector3(30.6,.014,-21),Vector3(58.2,.026,3.2))
	avenue(Vector3(-32,.014,-1),Vector3(3.2,.026,41))
	avenue(Vector3(33,.014,1),Vector3(3.2,.026,43))
	build_orchard()
	build_loading_yard()
	build_nursery()
	build_south_garden()

	for x in range(-76,77,9):
		tree(Vector3(x,0,-70),1.7)
		tree(Vector3(x,0,70),1.48)
	for z in range(-60,61,10):
		tree(Vector3(-84,0,z),1.6)
		tree(Vector3(84,0,z),1.5)

func avenue(center: Vector3, size: Vector3):
	var path := block(center,size,"54635a",false)
	if ultra:
		path.material_override = wet_floor

func build_orchard():
	signboard(Vector3(-43,2.4,16),"KEBUN PINUS")
	for point in [
		Vector3(-51,0,-26),Vector3(-46,0,-15),Vector3(-40,0,-25),
		Vector3(-54,0,-5),Vector3(-42,0,-4),Vector3(-50,0,7),
		Vector3(-39,0,12),Vector3(-51,0,27),Vector3(-45,0,34),
		Vector3(-35,0,31),Vector3(-28,0,-29)
	]:
		tree(point,1.32)
	for point in [Vector3(-47,0,-11),Vector3(-36,0,-15),Vector3(-48,0,11),Vector3(-39,0,26)]:
		cover(point,true)
	beacon(Vector3(-31,0,22),"8ccfab")
	beacon(Vector3(-53,0,-16),"8ccfab")

func build_loading_yard():
	signboard(Vector3(43,2.4,17),"PELATARAN MUAT")
	for point in [Vector3(42,0,-12),Vector3(50,0,-3),Vector3(43,0,6),Vector3(51,0,15),Vector3(40,0,24)]:
		block(point+Vector3.UP*1.17,Vector3(6.3,2.34,2.6),"6e5448")
		block(point+Vector3(0,2.36,0),Vector3(6.4,.07,2.7),"b38461",false)
		for offset in [-2.4,-.8,.8,2.4]:
			block(point+Vector3(offset,1.15,1.32),Vector3(.095,2.05,.055),"ad7e58",false)
	build_yard_deck()
	cover(Vector3(24,0,24),false)
	beacon(Vector3(35,0,10),"ffae60")
	beacon(Vector3(54,0,23),"ffae60")

func build_yard_deck():
	block(Vector3(48,1.05,32),Vector3(7,2.1,9),DECK)
	walk_ramp(48,22.5,27.5,2.1)
	walk_ramp(48,41.5,36.5,2.1)
	for x in [44.58,51.42]:
		glass(Vector3(x,2.65,32),Vector3(.16,1.1,9))
	beacon(Vector3(51.1,2.1,32),"ffae60")

func build_nursery():
	pavilion(Vector3(-16,0,-32),Vector2(12,10),"RUMAH BIBIT")
	pavilion(Vector3(20,0,-34),Vector2(11,11),"KONSERVATORIUM")
	cover(Vector3(6,0,-31),false)
	planter(Vector3(27,0,-27),Vector2(3.2,1.8))
	planter(Vector3(-24,0,-23),Vector2(3,1.6))
	beacon(Vector3(-6,0,-36),"a4d3ff")
	beacon(Vector3(28,0,-38),"a4d3ff")
	cover(Vector3(39,0,-33),true)
	cover(Vector3(50,0,-27),false)
	planter(Vector3(45,0,-38),Vector2(4.2,2.4))
	tree(Vector3(53,0,-37),1.2)

func build_south_garden():
	signboard(Vector3(-13,2.25,30),"TAMAN SELATAN")
	for point in [Vector3(-19,0,31),Vector3(-9,0,35),Vector3(10,0,27),Vector3(17,0,35),Vector3(28,0,33)]:
		planter(point,Vector2(4.1,2.1))
	for point in [Vector3(-23,0,38),Vector3(-16,0,24),Vector3(7,0,39),Vector3(22,0,28)]:
		cover(point,point.x<0)
	for point in [Vector3(-25,0,30),Vector3(-7,0,38),Vector3(26,0,38)]:
		tree(point)
	beacon(Vector3(-3,0,32),"f5d696")
	beacon(Vector3(23,0,37),"f5d696")

func build_outer_grounds():
	avenue(Vector3(0,.014,-55),Vector3(148,.026,3.4))
	avenue(Vector3(0,.014,55),Vector3(148,.026,3.4))
	avenue(Vector3(-73,.014,0),Vector3(3.4,.026,110))
	avenue(Vector3(73,.014,0),Vector3(3.4,.026,110))
	pavilion(Vector3(-28,0,-53),Vector2(12,8),"RUMAH KACA UTARA")
	pavilion(Vector3(29,0,56),Vector2(11,9),"GUDANG PERALATAN")
	for x in [-54,-14,15,49]:
		cover(Vector3(x,0,-48),x<0)
		cover(Vector3(x,0,49),x>0)
		supply_crate(Vector3(x+4,0,-59))
		planter(Vector3(x-4,0,61),Vector2(4.3,1.8))
	for side in [-1,1]:
		for z in [-38,-16,9,32]:
			cover(Vector3(66*side,0,z),side<0)
			planter(Vector3(69*side,0,z+6),Vector2(2.1,3.1))
			supply_crate(Vector3(62*side,0,z-4))
		tree(Vector3(75*side,0,-46),1.35)
		tree(Vector3(75*side,0,46),1.35)
		beacon(Vector3(71*side,0,0),"ffb466")

func build_pump_yard():
	pavilion(Vector3(-58,0,53),Vector2(10,8),"STASIUN POMPA")
	for point in [Vector3(-54,0,44),Vector3(-61,0,36),Vector3(-45,0,54)]:
		cover(point,point.x < -55)
		supply_crate(point+Vector3(1,0,-2.5))

func build_estate():
	for side in [-1,1]:
		avenue(Vector3(0,.014,side*108),Vector3(294,.026,4))
		avenue(Vector3(side*140,.014,0),Vector3(4,.026,218))
		avenue(Vector3(side*107,.014,0),Vector3(66,.026,4))
		avenue(Vector3(0,.014,side*82),Vector3(4,.026,54))
		pavilion(Vector3(side*116,0,side*58),Vector2(16,12),"GALERI KACA")
		pavilion(Vector3(-side*64,0,side*94),Vector2(14,11),"KEBUN BIBIT")
		for x in range(-150,151,30):
			var z: float = side*(123+8*sin(x))
			cover(Vector3(x,0,z),x*side>0)
			supply_crate(Vector3(x+6,0,z+5))
			planter(Vector3(x-8,0,side*84),Vector2(6,2))
		for z in range(-90,91,24):
			cover(Vector3(side*156,0,z),z<0)
			cover(Vector3(side*101,0,z+4),z>0)
			tree(Vector3(side*127,0,z-3),1.8)

var tower_lights: Array[OmniLight3D] = []
var light_refresh := 0.0

func build_light_towers():
	for side in [-1,1]:
		for x in range(-144,145,36):
			light_tower(Vector3(x+5,0,side*103), "ffdb9a")
		for z in range(-72,73,36):
			light_tower(Vector3(side*135,0,z+5), "a3edff")
			light_tower(Vector3(side*78,0,z-4), "ffdb9a")
		for x in [-38,0,38]:
			light_tower(Vector3(x+4,0,side*46), "a3edff")
		light_tower(Vector3(side*21,0,side*10), "ffdb9a")

func light_tower(at: Vector3, tint: String):
	block(at+Vector3.UP*4,Vector3(.32,8,.32),FRAME)
	block(at+Vector3.UP*7.9,Vector3(3.6,.4,1.1),STONE,false)
	block(at+Vector3.UP*7.66,Vector3(3.35,.15,.94),tint,false,true)
	block(at+Vector3.UP*7.94,Vector3(.34,.54,1.14),"ff5548",false,true)
	var light := lamp(at+Vector3.UP*7.3,tint,24.0)
	light.light_energy = 5.0
	light.shadow_enabled = false
	light.visible = false
	tower_lights.append(light)

func _process(delta: float):
	if tower_lights.is_empty():
		return
	light_refresh -= delta
	if light_refresh > 0:
		return
	light_refresh = .25
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# Keep distant fixtures visible without spending mobile lights on them.
	for light in tower_lights:
		light.visible = light.global_position.distance_squared_to(camera.global_position)<38.0*38.0
