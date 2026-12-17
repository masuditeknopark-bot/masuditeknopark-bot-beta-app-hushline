extends Node3D

var materials := {}

func block(p: Vector3, size: Vector3, tint: String, solid := true, glow := false) -> MeshInstance3D:
	var key := tint + str(glow)
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_VERTEX
		if glow and is_inside_tree() and get_viewport().get_meta("ultra_graphics",false):
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			mat.emission_enabled = true
			mat.emission = Color(tint)
			mat.emission_energy_multiplier = 1.7
		materials[key] = mat
	var piece := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	piece.mesh = mesh
	piece.material_override = materials[key]
	piece.position = p
	add_child(piece)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		body.add_child(shape)
		piece.add_child(body)
	return piece

func lamp(p: Vector3, tint: String, radius := 7.0) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = p
	light.light_color = Color(tint)
	light.omni_range = radius
	light.light_energy = 2.4
	add_child(light)
	return light

func signboard(p: Vector3, caption: String):
	var label := Label3D.new()
	label.position = p
	label.text = caption
	label.pixel_size = 0.009
	label.modulate = Color("f8d498")
	add_child(label)
