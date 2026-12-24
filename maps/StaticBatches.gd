extends RefCounted

# Small spatial groups allow frustum culling while sharing one draw per material type.
const CELL := 32.0

static func build(arena: Node3D):
	var groups := {}
	var distant_crowns := {}
	var solid := StandardMaterial3D.new()
	solid.vertex_color_use_as_albedo = true
	solid.vertex_color_is_srgb = true
	solid.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var emissive := solid.duplicate() as StandardMaterial3D
	emissive.emission_enabled = true
	emissive.emission = Color.WHITE
	emissive.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	emissive.emission_energy_multiplier = 1.7
	var glow := solid.duplicate() as StandardMaterial3D
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for piece in arena.get_children():
		if not piece is MeshInstance3D or not piece.visible:
			continue
		var mat := piece.material_override as StandardMaterial3D
		if not mat or mat.metallic>0 or mat.albedo_texture:
			continue
		var kind := 0
		if piece.mesh is BoxMesh:
			if piece.mesh.size.length()>CELL:
				continue
			kind = 1 if mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED else 0
			if mat.transparency:
				kind = -1
			elif mat.emission_enabled:
				kind = -2
			elif piece.get_child_count() and piece.mesh.size.length() > 4.0 and piece.mesh.size.y > .8:
				var occlusion := OccluderInstance3D.new()
				var bounds := BoxOccluder3D.new()
				bounds.size = piece.mesh.size*.98
				occlusion.occluder = bounds
				occlusion.transform = piece.transform
				arena.add_child(occlusion)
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
		var center := Vector3(key.x+.5,0,key.z+.5)*CELL
		var batch: GeometryInstance3D
		if key.y >= 2 or key.y == -1:
			# Foliage and glass share one material, so no instance tint is needed.
			var chunk := preload("res://maps/VisualChunk.gd").new()
			chunk.source = pieces[0].mesh if key.y >= 2 else BoxMesh.new()
			chunk.material_override = pieces[0].material_override
			if key.y >= 2:
				if not distant_crowns.has(key.y):
					var crown := chunk.source.duplicate() as CylinderMesh
					crown.radial_segments = 5
					crown.cap_top = false
					distant_crowns[key.y] = crown
				chunk.distant = distant_crowns[key.y]
			for piece in pieces:
				var local: Transform3D = piece.transform
				local.origin -= center
				if piece.mesh is BoxMesh:
					local.basis = local.basis.scaled_local(piece.mesh.size)
				chunk.transforms.append(local)
			batch = chunk
		else:
			var merged := MeshInstance3D.new()
			merged.mesh = merge_boxes(pieces,center)
			merged.material_override = glow if key.y == 1 else (emissive if key.y == -2 else solid)
			batch = merged
		batch.position = center
		if key.y == 1 or key.y < 0:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for piece in pieces:
			# Physics and navigation still use the original StaticBody3D children.
			piece.hide()
			piece.mesh = null
			piece.material_override = null
			if piece.get_child_count() == 0:
				piece.queue_free()
		arena.add_child(batch)

# Store each box tint in the vertex buffer instead of a MultiMesh color attribute.
static func merge_boxes(pieces: Array, center: Vector3) -> ArrayMesh:
	var unit := BoxMesh.new().get_mesh_arrays()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for piece in pieces:
		var offset := vertices.size()
		var local: Transform3D = piece.transform
		local.origin -= center
		local.basis = local.basis.scaled_local(piece.mesh.size)
		var normal_basis := local.basis.inverse().transposed()
		var tint: Color = piece.material_override.albedo_color
		for i in unit[Mesh.ARRAY_VERTEX].size():
			vertices.append(local * unit[Mesh.ARRAY_VERTEX][i])
			normals.append((normal_basis * unit[Mesh.ARRAY_NORMAL][i]).normalized())
			colors.append(tint)
		for index in unit[Mesh.ARRAY_INDEX]:
			indices.append(offset + index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
