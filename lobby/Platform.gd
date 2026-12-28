extends Node3D

# Center of the selection carousel in the UI, expressed as a viewport fraction.
const STAGE_X := .723
const CAMERA_Z := 4.95

var profile := preload("res://characters/survivors/dummy.tres")
var model
var elapsed := 0.0
var low_power_mode := false
var cam := Camera3D.new()
var panels := {}
var display_rig := Node3D.new()

func _ready():
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.position = Vector3(0,1.48,CAMERA_Z)
	cam.rotation.x = -.112
	cam.fov = 39
	add_child(cam)
	cam.current = true
	add_child(display_rig)
	get_viewport().size_changed.connect(fit_stage)
	fit_stage()
	_box(Vector3(0,-.29,0),Vector3(25,.23,18),"0c0c16")
	_box(Vector3(0,1.6,-4.1),Vector3(25,7,.3),"100914")
	for i in range(-7,8):
		var x := i*1.29
		_box(Vector3(x,1.7,-3.7),Vector3(1.1,4,.15),"14131e")
		_box(Vector3(x-.22,1.7,-3.5),Vector3(.36,4.1,.34),"190e19")
		_box(Vector3(x-.41,1.7,-3.36),Vector3(.022,4.1,.17),"681a2b",true)
		for y in [.72,2.58]:
			_box(Vector3(x-.22,y,-3.36),Vector3(.5,.23,.22),"242235")
	for side in [-1,1]:
		for i in 4:
			var x: float = side*(2.06+i*.47)
			_rig_block(Vector3(x,1.45,-2.1),Vector3(.27,4,.32),"180f1d")
			_rig_block(Vector3(x,1.8,-1.91),Vector3(.038,1.97,.027),"ae2734",true)
			_rig_block(Vector3(x,1.08,-1.89),Vector3(.051,.46,.025),"ff5963",true)
	for i in range(-5,6):
		_rig_block(Vector3(0,-.17,i*.6),Vector3(17,.01,.014),"322033",true)
		_rig_block(Vector3(i*.76,-.17,0),Vector3(.014,.01,8),"322033",true)
	# Matte dais and crimson halo use a handful of shared materials.
	_disc(1.18,.05,-.115,"180f1e")
	_disc(1.16,.027,-.076,"e92844",true)
	_disc(1.12,.11,-.06,"2d222b")
	_disc(.95,.013,-.005,"19131f")
	_disc(.58,.007,.001,"0d0911")
	for i in 32:
		var angle := i*TAU/32
		_rig_block(Vector3(sin(angle),.002,cos(angle))*1.037,
			Vector3(.079,.01,.097),"f24655" if i%4==0 else "6e2739",true,Basis(Vector3.UP,angle))
	var halo := Vector3(.25,1.034,-1.03)
	for i in 40:
		var angle := i*TAU/40
		var edge := Vector3(cos(angle),sin(angle),0)
		_rig_block(halo+edge*1.40,Vector3(.164,.218,.135),"1c1723",false,Basis(Vector3.BACK,angle))
		_rig_block(halo+edge*1.37+Vector3(0,0,.08),
			Vector3(.036,.209,.025),"ff5161" if i%5 else "962339",true,Basis(Vector3.BACK,angle))
	_flush_boxes()
	_add_halo(halo)
	_light(Vector3(.7,2.2,-1.4),"fa1539",4.7,4.2)
	_light(Vector3(-1.7,2.4,2.5),"ffe5dd",5,1.5)
	_light(Vector3(1.8,1.6,1.05),"ff2746",3,1.15)
	show_character(profile)

func fit_stage():
	var viewport := get_viewport().get_visible_rect().size
	var aspect := viewport.x/maxf(1,viewport.y)
	# Keep large silhouettes clear of the controls on 4:3 tablets.
	cam.fov = rad_to_deg(2*atan(.354*maxf(1,1.72/aspect)))
	display_rig.position.x = (STAGE_X-.5)*2*CAMERA_Z*tan(deg_to_rad(cam.fov)*.5)*aspect

# Batch over 200 panels and lamps into four MultiMesh draws for mobile.
func _box(at: Vector3, size: Vector3, tint: String, glow := false, rig := false, rotation_basis := Basis.IDENTITY):
	var key := int(glow)+int(rig)*2
	if not panels.has(key):
		panels[key] = []
	panels[key].append([Transform3D(rotation_basis.scaled_local(size),at),Color(tint)])

func _rig_block(at: Vector3, size: Vector3, tint: String, glow := false, rotation_basis := Basis.IDENTITY):
	_box(at,size,tint,glow,true,rotation_basis)

func _flush_boxes():
	var cube := BoxMesh.new()
	for key in panels:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = cube
		batch.instance_count = panels[key].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,panels[key][i][0])
			batch.set_instance_color(i,panels[key][i][1])
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if key%2 else BaseMaterial3D.SHADING_MODE_PER_VERTEX
		var piece := MultiMeshInstance3D.new()
		piece.multimesh = batch
		piece.material_override = mat
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(display_rig if key>1 else self).add_child(piece)
	panels.clear()

func _disc(radius: float, height: float, y: float, tint: String, glow := false):
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var piece := MeshInstance3D.new()
	piece.position.y = y
	piece.mesh = mesh
	piece.material_override = mat
	display_rig.add_child(piece)

func _light(at: Vector3, tint: String, radius: float, power: float):
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = Color(tint)
	light.omni_range = radius
	light.light_energy = power
	display_rig.add_child(light)

func _add_halo(at: Vector3):
	var light := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(4.75,4.75)
	light.mesh = mesh
	light.position = at+Vector3(0,0,.107)
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
void fragment() {
	float d = length(UV - 0.5);
	float glow = 1.0 - smoothstep(0.0, 0.16, abs(d-0.287));
	float soft = 1.0 - smoothstep(0.13, 0.47, d);
	ALBEDO = vec3(0.77, 0.04, 0.086);
	ALPHA = clamp(glow*glow*0.42 + soft*0.25, 0.0, 1.0);
}
"""
	mat.shader = shader
	light.material_override = mat
	display_rig.add_child(light)

func show_character(selection: Resource):
	profile = selection
	if is_instance_valid(model):
		model.queue_free()
	model = load(profile.get_meta("model")).new()
	display_rig.add_child(model)
	model.dress(profile)
	model.process_mode = Node.PROCESS_MODE_DISABLED if low_power_mode else Node.PROCESS_MODE_INHERIT
	model.scale = Vector3.ONE * (2.15 / float(profile.get_meta("visual_height",2.15)))
	if profile.resource_name == "Azure": model.scale *= .86
	model.rotation.y = -.38
	model.reset_physics_interpolation()

func set_low_power_mode(enabled: bool):
	low_power_mode = enabled
	if is_instance_valid(model):
		model.process_mode = Node.PROCESS_MODE_DISABLED if enabled else Node.PROCESS_MODE_INHERIT

func _process(delta):
	if not is_visible_in_tree():
		return
	elapsed += delta
	model.rotation.y = -.38+sin(elapsed*.8)*.31
	model.scale.y = model.scale.x * (1+sin(elapsed*2)*.008)
	if model.has_method("animate_idle_preview"):
		model.animate_idle_preview(delta)
