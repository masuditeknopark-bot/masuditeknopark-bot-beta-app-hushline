extends SceneTree

# Run after importing the source GLB. Keep texture and vertex attributes per material.
func _initialize():
	var model := preload("res://assets/new_glass_houses.glb").instantiate()
	var batches := {}
	var mount := Transform3D(Basis.IDENTITY*40,Vector3.UP*13.8)
	for part in model.find_children("*","MeshInstance3D",true,false):
		var pose: Transform3D = part.transform
		var parent = part.get_parent()
		while parent:
			pose = parent.transform*pose
			parent = parent.get_parent()
		var material = part.mesh.surface_get_material(0)
		if not batches.has(material):
			var batch := SurfaceTool.new()
			batch.begin(Mesh.PRIMITIVE_TRIANGLES)
			batch.set_material(material)
			batches[material] = batch
		batches[material].append_from(part.mesh,0,mount*pose)
	var merged := ArrayMesh.new()
	for material in batches:
		batches[material].commit(merged)
	print(merged.get_surface_count()," ",merged.get_aabb())
	model.free()
	quit(ResourceSaver.save(merged,"res://maps/NewGlass.res",ResourceSaver.FLAG_COMPRESS))
