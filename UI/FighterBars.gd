extends Node3D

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
	var back_material := StandardMaterial3D.new()
	back_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	back_material.albedo_color = Color("17191d")
	background.material_override = back_material
	background.position.y = y
	add_child(background)
	var fill := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(.78,.055)
	fill.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = tint
	material.no_depth_test = false
	fill.material_override = material
	fill.position.y = y
	fill.position.z = .005
	add_child(fill)
	return fill

func set_values(hp: float, hp_max: float, energy: float, energy_max: float):
	hp_bar.scale.x = clampf(hp / maxf(hp_max,1.0),0.0,1.0)
	stamina_bar.scale.x = clampf(energy / maxf(energy_max,1.0),0.0,1.0)

func _process(_delta: float):
	if is_instance_valid(actor):
		visible = actor.health.current > 0 and not actor.condition.is_invisible()
		set_values(actor.health.current,actor.health.maximum,actor.stamina.current,actor.stamina.maximum)
