extends RefCounted

const Pieces := preload("res://scripts/Set.gd")

static func spawn(actor: Node, kind: StringName, seconds := 0.0) -> Node3D:
	var model := build(kind)
	actor.get_parent().add_child(model)
	model.add_to_group("network_effect")
	model.set_meta("effect",String(kind))
	if seconds > 0:
		model.get_tree().create_timer(seconds,false,true).timeout.connect(model.queue_free)
	return model

# Unit-sized effects also used by remote clients with the authority's transform.
static func build(kind: StringName) -> Node3D:
	var model := Pieces.new()
	match kind:
		&"elixir":
			model.block(Vector3.ZERO,Vector3(.24,.28,.24),"48d6b4",false,true)
			model.block(Vector3(0,.17,0),Vector3(.13,.11,.13),"ffbe80",false,true)
			for side in [-1,1]:
				for size in [Vector3(.16,.045,.01),Vector3(.045,.16,.01)]:
					model.block(Vector3(0,0,.121*side),size,"f1fff4",false,true)
		&"medicated":
			var dome := SphereMesh.new()
			dome.is_hemisphere = true
			dome.radial_segments = 28
			dome.rings = 8
			dome.radius = 1
			dome.height = 1
			add_luminous_mesh(model,dome,Color("59f6b022"))
			ring(model,Color("57edbe"))
			for i in 8:
				var angle := TAU*i/8
				var point := Vector3(0,.17,.95).rotated(Vector3.UP,angle)
				for size in [Vector3(.12,.034,.012),Vector3(.034,.12,.012)]:
					var stroke := model.block(point,size,"b3fff0",false,true)
					stroke.rotation.y = angle
		&"slice":
			ring(model,Color("ff9957"))
			for i in 8:
				var angle := TAU*i/8
				var point := Vector3(0,.25,.77).rotated(Vector3.UP,angle)
				var flare := model.block(point,Vector3(.40,.016,.03),"ffebad",false,true)
				flare.rotation = Vector3(0,angle,.17)
		&"shot":
			model.block(Vector3.ZERO,Vector3(.028,.028,1),"ffeab7",false,true)
	return model

static func ring(model: Node3D, tint: Color):
	var mesh := TorusMesh.new()
	mesh.inner_radius = .98
	mesh.outer_radius = 1
	mesh.rings = 40
	mesh.ring_segments = 5
	add_luminous_mesh(model,mesh,tint).position.y = .012

static func add_luminous_mesh(model: Node3D, mesh: Mesh, tint: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if tint.a < 1:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	part.material_override = material
	model.add_child(part)
	return part
