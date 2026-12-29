extends MeshInstance3D

func _ready():
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.5,13)
	mesh = plane
	position = Vector3(0,.25,-4.8)
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/HackWave.gdshader")
	material_override = mat
	var tween := create_tween()
	tween.tween_method(func(distance: float): mat.set_shader_parameter("travel",distance),0.0,11.3,11.3/19.0)
