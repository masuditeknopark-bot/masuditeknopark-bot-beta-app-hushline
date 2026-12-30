extends RefCounted

static func relative_transform(node: Node3D, actor: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	while node != actor:
		result = node.transform * result
		node = node.get_parent_node_3d()
	return result

static func attach(actor: Node3D, scene: PackedScene, killer: bool) -> Array:
	var model := scene.instantiate() as Node3D
	actor.add_child(model)
	var mount := Transform3D(Basis(Vector3.UP, PI/2) * 31.0, Vector3.UP * (1.045 if killer else .93))
	var parts := []
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var key: String = mesh.name.get_slice("_", 0)
		var local := mount * relative_transform(mesh, actor)
		var joint := actor
		if key.begins_with("Left"):
			joint = actor.limbs[2 if key.contains("Leg") else 3]
		elif key.begins_with("Right"):
			joint = actor.limbs[0 if key.contains("Leg") else 1]
		elif killer:
			if key == "Firebrand1":
				joint = actor.limbs[3]
			elif key.begins_with("Cape"):
				joint = actor.cape
			elif key == "Wings1":
				joint = actor.wings[0]
			elif key.begins_with("Head") or key.begins_with("Hood") or key.begins_with("Horn") or key in ["Coolguihead1", "Facegui1"]:
				joint = actor.face
		else:
			if key.begins_with("Armpouch"):
				joint = actor.limbs[3 if key == "Armpouch0011" else 1]
			elif key.begins_with("Kneeguards"):
				joint = actor.limbs[2 if key == "Kneeguards0011" else 0]
			elif key.begins_with("Screenhead") or key in ["Bunhead1", "Buns1", "Glasses1", "Headphones1", "Hood1"]:
				joint = actor.neck_pivot
			else:
				joint = actor.torso_pivot
		local = relative_transform(joint, actor).affine_inverse() * local
		mesh.owner = null
		mesh.reparent(joint, false)
		mesh.transform = local
		# The GLB already reverses the outline shells. Keep their back faces hidden.
		var outline := key.contains("outline")
		if killer and (outline or key == "Firebrand1" or key.to_lower().contains("gui") or key == "Wings1"):
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface).duplicate() as BaseMaterial3D
				if outline:
					material.cull_mode = BaseMaterial3D.CULL_BACK
				material.emission_enabled = true
				material.emission_texture = material.albedo_texture
				material.emission = Color("452d31") if key == "Firebrand1" else Color.BLACK
				material.emission_energy_multiplier = 2.6 if key == "Firebrand1" else (1.55 if outline else 1.05)
				mesh.set_surface_override_material(surface, material)
		parts.append(mesh)
	model.free()
	return parts
