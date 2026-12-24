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
			health_bottle(model)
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
		&"shockwave":
			for side in [-1,1]:
				model.block(Vector3(side*.5,.05,0),Vector3(.012,.04,1),"9beaff",false,true)
				model.block(Vector3(0,.05,side*.5),Vector3(1,.04,.012),"9beaff",false,true)
			ring(model,Color("ccfaff"))
			model.get_child(-1).scale = Vector3(.5,1,.5)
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

static var shared_ring: TorusMesh

static func ring(model: Node3D, tint: Color):
	if not shared_ring:
		shared_ring = TorusMesh.new()
		shared_ring.inner_radius = .98
		shared_ring.outer_radius = 1
		shared_ring.rings = 40
		shared_ring.ring_segments = 5
	add_luminous_mesh(model,shared_ring,tint).position.y = .012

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

static func health_bottle(model: Pieces):
	for row in [[0,.34,.108,.108,"15473c"],[.19,.04,.108,.042,"15473c"],
			[.268,.116,.042,.042,"15473c"],[.318,.03,.05,.05,"236352"],
			[.35,.04,.04,.04,"362a26"]]:
		var part := model.block(Vector3(0,row[0],0),Vector3.ONE,row[4],false)
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = 16
		cylinder.height = row[1]
		cylinder.bottom_radius = row[2]
		cylinder.top_radius = row[3]
		part.mesh = cylinder
	for side in [-1,1]:
		model.block(Vector3(0,0,side*.109),Vector3(.155,.247,.01),"fffdf2",false)
		var heart := MeshInstance3D.new()
		var fan := ImmediateMesh.new()
		var green := StandardMaterial3D.new()
		green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		green.cull_mode = BaseMaterial3D.CULL_DISABLED
		green.albedo_color = Color("1cdc46")
		fan.surface_begin(Mesh.PRIMITIVE_TRIANGLES,green)
		for i in 32:
			fan.surface_add_vertex(Vector3.ZERO)
			for j in [i,i+1]:
				var a: float = TAU*j/32
				var y := 13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)
				fan.surface_add_vertex(Vector3(16*sin(a)*sin(a)*sin(a),y,0)*.004)
		fan.surface_end()
		heart.mesh = fan
		heart.position = Vector3(0,.035,side*.117)
		model.add_child(heart)
		var caption := Label3D.new()
		caption.outline_size = 0
		caption.pixel_size = .00135
		caption.position.z = side*.117
		caption.rotation.y = PI if side<0 else 0
		model.add_child(caption)
		caption.text = "HEALTH"
		caption.modulate = Color("12523e")
		caption.font_size = 26
		caption.position.y = -.078
