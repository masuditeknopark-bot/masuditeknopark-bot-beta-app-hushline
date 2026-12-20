extends RefCounted

# Small spatial groups allow frustum culling while sharing one draw per material type.
const CELL := 22.0

static func build(arena: Node3D):
	var groups := {}
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var solid := StandardMaterial3D.new()
	solid.vertex_color_use_as_albedo = true
	solid.vertex_color_is_srgb = true
	solid.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var glow := solid.duplicate() as StandardMaterial3D
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for piece in arena.get_children():
		if not piece is MeshInstance3D or not piece.visible:
			continue
		var mat := piece.material_override as StandardMaterial3D
		if not mat or mat.transparency or mat.emission_enabled or mat.metallic>0 or mat.albedo_texture:
			continue
		var kind := 0
		if piece.mesh is BoxMesh:
			if piece.mesh.size.length()>CELL:
				continue
			kind = 1 if mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED else 0
		elif piece.mesh is CylinderMesh:
			kind = 2+roundi(piece.mesh.bottom_radius*100)
		else:
			continue
		var key := Vector3i(floori(piece.position.x/CELL),kind,floori(piece.position.z/CELL))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(piece)
	for key in groups:
		var pieces: Array = groups[key]
		if pieces.size()<2:
			continue
		var batch := MultiMeshInstance3D.new()
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.use_colors = true
		data.mesh = box if key.y<2 else pieces[0].mesh
		data.instance_count = pieces.size()
		batch.position = Vector3(key.x+.5,0,key.z+.5)*CELL
		batch.material_override = glow if key.y==1 else solid
		if key.y==1:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in pieces.size():
			var piece: MeshInstance3D = pieces[i]
			var local := piece.transform
			local.origin -= batch.position
			if piece.mesh is BoxMesh:
				local.basis = local.basis.scaled_local(piece.mesh.size)
			data.set_instance_transform(i,local)
			data.set_instance_color(i,piece.material_override.albedo_color)
			# Physics and navigation still use the original StaticBody3D children.
			piece.hide()
		batch.multimesh = data
		arena.add_child(batch)
