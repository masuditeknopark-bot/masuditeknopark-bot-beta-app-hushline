extends Node3D

const FILL_WIDTH := .78
var hp_bar: MeshInstance3D
var stamina_bar: MeshInstance3D
var actor

func _ready():
	position.y = 2.35
	hp_bar = make_bar(Color("e95555"), 0.12)
	stamina_bar = make_bar(Color("e5c65b"), 0.0)

func make_bar(tint: Color, y: float) -> MeshInstance3D:
	var background := MeshInstance3D.new()
	var back_mesh := QuadMesh.new()
	back_mesh.size = Vector2(.85,.095)
	background.mesh = back_mesh
	background.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var back_material := StandardMaterial3D.new()
	back_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back_material.albedo_color = Color("17191d")
	background.material_override = back_material
	background.position.y = y
	add_child(background)
	var fill := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(FILL_WIDTH,.055)
	fill.mesh = mesh
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	fill.material_override = material
	fill.position.y = y
	fill.position.z = .005
	add_child(fill)
	return fill

func set_values(hp: float, hp_max: float, energy: float, energy_max: float):
	set_fill(hp_bar,hp / maxf(hp_max,1.0))
	set_fill(stamina_bar,energy / maxf(energy_max,1.0))

func set_fill(bar: MeshInstance3D, fraction: float):
	var amount := clampf(fraction,0.0,1.0)
	bar.visible = amount > 0.0
	bar.scale.x = maxf(amount,.001)
	bar.position.x = (amount-1.0)*FILL_WIDTH*.5

func _process(_delta: float):
	var camera := get_viewport().get_camera_3d()
	if camera and visible:
		global_basis = camera.global_basis.orthonormalized()
	if is_instance_valid(actor):
		visible = actor.health.current > 0 and not actor.condition.is_invisible()
		set_values(actor.health.current,actor.health.maximum,actor.stamina.current,actor.stamina.maximum)
