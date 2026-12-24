extends RefCounted

# Small spatial groups allow frustum culling while sharing one draw per material type.
const CELL := 32.0

static func build(arena: Node3D):
	var groups := {}
	var distant_crowns := {}
	var box := BoxMesh.new()
	box.size = Vector3.ONE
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
		var batch := preload("res://maps/VisualChunk.gd").new()
		batch.source = box if key.y<2 else pieces[0].mesh
		if batch.source is CylinderMesh:
			if not distant_crowns.has(key.y):
				var crown := batch.source.duplicate() as CylinderMesh
				crown.radial_segments = 5
				crown.cap_top = false
				distant_crowns[key.y] = crown
			batch.distant = distant_crowns[key.y]
		batch.position = Vector3(key.x+.5,0,key.z+.5)*CELL
		batch.material_override = glow if key.y==1 else solid
		if key.y == -1:
			batch.material_override = pieces[0].material_override
		elif key.y == -2:
			batch.material_override = emissive
		if key.y == 1 or key.y < 0:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in pieces.size():
			var piece: MeshInstance3D = pieces[i]
			var local := piece.transform
			local.origin -= batch.position
			if piece.mesh is BoxMesh:
				local.basis = local.basis.scaled_local(piece.mesh.size)
			batch.transforms.append(local)
			batch.colors.append(piece.material_override.albedo_color)
			# Physics and navigation still use the original StaticBody3D children.
			piece.hide()
			piece.mesh = null
			piece.material_override = null
			if piece.get_child_count() == 0:
				piece.queue_free()
		arena.add_child(batch)
