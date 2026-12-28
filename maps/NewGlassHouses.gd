extends "res://scripts/Set.gd"

const TITLE := "New Glass Houses"
const SIZE := Vector2(125.6,125.6)
const MODEL := preload("res://maps/NewGlass.res")
const HUNTER_SPAWN := Vector3(0,.05,-56)
const SURVIVOR_SPAWN := Vector3(0,.05,12)
static var solid: ConcavePolygonShape3D

func footprint() -> Vector2:
	return SIZE

func _ready():
	var house := MeshInstance3D.new()
	house.mesh = MODEL
	for i in MODEL.get_surface_count():
		var source := MODEL.surface_get_material(i)
		var indoor := source.resource_name in ["Part16Mtl","Part17Mtl"]
		if indoor or source.resource_name == "Part360Mtl":
			var ground := ShaderMaterial.new()
			ground.shader = preload("res://maps/StudGround.gdshader")
			ground.set_shader_parameter("soil", source.albedo_color)
			ground.set_shader_parameter("indoor", indoor)
			house.set_surface_override_material(i, ground)
		if source.resource_name.begins_with("Lanternneon"):
			var glow := source.duplicate() as StandardMaterial3D
			glow.emission_enabled = true
			glow.emission = Color("ffad57")
			glow.emission_energy_multiplier = 2.5
			house.set_surface_override_material(i,glow)
	add_child(house)
	# Side approaches to the bottom landing beside the yellow crates.
	for z in [-15.4,-10.6]:
		block(Vector3(25.8,.1,z),Vector3(1.98,.2,.4),"917867",false)
	# Fill the gap between the side ledge and the last step by the lamp.
	block(Vector3(36.2,7.1,-22.6),Vector3(1.2,.2,1.2),"917867",false)
	# Highlight both tread edges at the upper doorway.
	for i in 2:
		block(Vector3(27.15-.8*i,8.4+.4*i,52),Vector3(.11,.025,6.4),"ffb869",false)
	if not solid:
		solid = walkable_shape()
		solid.backface_collision = true
	var body := StaticBody3D.new()
	add_child(body)
	var shape := CollisionShape3D.new()
	shape.shape = solid
	body.add_child(shape)
	for point in preload("res://gameplay/RelayObjectives.gd").POINTS:
		block(point+Vector3.UP*.48,Vector3(.75,.96,.55),"2f4249")
		block(point+Vector3.UP*.99,Vector3(.78,.1,.59),"6ae5ff",false,true)
		signboard(point+Vector3.UP*1.45,"RELAI")
		lamp(point+Vector3.UP*1.1,"6ae5ff",4.5)

# Cover the vertical risers with walkable faces, keeping the visible steps.
static func add_ramp(faces: PackedVector3Array, start: Vector3, end: Vector3, width: float):
	var side := Vector3.UP.cross(end-start).normalized()*width*.5
	faces.append_array([start-side,start+side,end+side,start-side,end+side,end-side])

static func walkable_shape() -> ConcavePolygonShape3D:
	var faces := MODEL.get_faces()
	# Exterior stairs and the short apron before the taller flight.
	add_ramp(faces,Vector3(-27.4,-.02,39.5),Vector3(-27.4,2.83,45.2),5.2)
	add_ramp(faces,Vector3(23.95,-.02,-13),Vector3(24.8,.42,-13),4.4)
	add_ramp(faces,Vector3(26.6,.38,-13),Vector3(32,3.64,-13),4.4)
	add_ramp(faces,Vector3(32,3.64,-13),Vector3(32.8,4.02,-13),4.4)
	add_ramp(faces,Vector3(25.8,-.02,-16.08),Vector3(25.8,.42,-15.2),2)
	add_ramp(faces,Vector3(25.8,-.02,-9.92),Vector3(25.8,.42,-10.8),2)
	# The second flight turns north at the four-metre landing.
	add_ramp(faces,Vector3(40.6,3.98,-12.7),Vector3(40.6,4.43,-13.6),7.6)
	add_ramp(faces,Vector3(40.6,4.38,-15.4),Vector3(40.6,5.64,-17.6),7.6)
	# Join the stair surface to the side ledge without a vertical lip.
	# Each cross section runs from the left edge to the outer wall.
	var previous := PackedVector3Array()
	for row in [[-17.6,5.64,5.64],[-20.4,6.44,7.22],[-22.0,6.91,7.22],[-23.2,7.24,7.24]]:
		var section := PackedVector3Array([
			Vector3(36.8,row[2],row[0]),Vector3(39.0,row[1],row[0]),Vector3(44.4,row[1],row[0])])
		if not previous.is_empty():
			for i in 2:
				faces.append_array([previous[i+1],previous[i],section[i],
					previous[i+1],section[i],section[i+1]])
		previous = section
	add_ramp(faces,Vector3(36.2,7.22,-22),Vector3(36.2,7.24,-23.2),1.2)
	add_ramp(faces,Vector3(39.6,7.24,-23.2),Vector3(39.6,7.62,-25.2),9.6)
	# Approach the same ledge from the lower shelf on its opposite side.
	add_ramp(faces,Vector3(31.6,6.38,-18.6),Vector3(33.2,7.22,-18.6),3.6)
	# Two entrances and the interior stairs to the upper level.
	add_ramp(faces,Vector3(22,-.02,37.2),Vector3(23.6,.83,37.2),4.8)
	add_ramp(faces,Vector3(38,-.02,15.2),Vector3(38,.83,16.8),4.4)
	add_ramp(faces,Vector3(46.5,.78,55),Vector3(32,8.04,55),6)
	# Two more steps lead from the landing to the balcony.
	add_ramp(faces,Vector3(28.1,7.98,52),Vector3(26.4,8.84,52),6.4)
	var result := ConcavePolygonShape3D.new()
	result.set_faces(faces)
	return result
