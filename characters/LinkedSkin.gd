extends Node3D

var joints := []
var sword_grips: Array[Node3D] = []
var chains: MultiMesh
var elapsed := 0.0

var dragon := false

func build(hack: bool, noir := false, asset := ""):
	dragon = hack or asset in ["opera_gx_1x1x1x1_digital_rider","toon_1x1x1x1"]
	var opera := asset.begins_with("opera")
	var toon := asset.begins_with("toon")
	if asset.is_empty():
		asset = "hacklord" if hack else ("noir_john_doe" if noir else "geometry")
	var model = load("res://assets/"+asset+".glb").instantiate()
	add_child(model)
	var unit := .32 if hack else (.34 if dragon else .39)
	var mount := Transform3D(Basis(Vector3.UP,PI if hack or toon else PI/2)*unit*(100.0/1.21 if noir else 100.0),Vector3.UP*unit*3)
	if asset == "obby_john_doe":
		mount.basis = Basis(Vector3.UP,PI/2)*unit*(100.0/1.3)
	if opera:
		mount = Transform3D(Basis(Vector3.UP,PI/2)*unit,Vector3(0,.06,-.6*unit))
	for offset in [Vector3(-.5,-1,0),Vector3(.5,-1,0),Vector3(-1.5,.8,0),Vector3(1.5,.8,0)]:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = Vector3.UP*unit*3 + offset*unit
		joints.append(pivot)
	if hack:
		for i in 2:
			var wrist := Node3D.new()
			joints[2+i].add_child(wrist)
			wrist.position = Vector3(-.49 if i==0 else .49,.73,.28)-joints[2+i].position
			sword_grips.append(wrist)
	for part in model.find_children("*","MeshInstance3D",true,false):
		var key: String = part.name.get_slice("_",0)
		var local: Transform3D = part.transform
		var ancestor = part.get_parent()
		while ancestor != self:
			local = ancestor.transform*local
			ancestor = ancestor.get_parent()
		local = mount*local
		var target: Node3D = self
		if toon:
			var center: Vector3 = local * part.get_aabb().get_center()
			if center.x < -2.5*unit:
				var side := -1 if center.x < -3.2*unit else 1
				target = joints[2 if side < 0 else 3]
				var grip := Vector3(-3.6 if side < 0 else -2.9,3,-1.32)*unit
				var turn := Basis(Vector3.RIGHT,.52)*Basis(Vector3.UP,side*.48)
				local = Transform3D(turn,Vector3(side*1.5,1.42,.1)*unit-turn*grip)*local
			elif absf(center.x)>unit:
				target = joints[2 if center.x<0 else 3]
			elif center.y < 1.6*unit:
				target = joints[0 if center.x<0 else 1]
		match key:
			"Rightleg1": target = joints[0]
			"Leftleg1": target = joints[1]
			"Rightarm1": target = joints[2]
			"Leftarm1": target = joints[3]
			"Rider1": target = joints[1]
			"Rider2": target = joints[0]
			"Rider3": target = joints[3]
			"Rider4": target = joints[2]
			"Pantssleevelow0011","Shoeslow0011": target = joints[0]
			"Leglow1","Pantssleevelow1","Shoeslow1": target = joints[1]
			"Corruptedarmlow1","Gunlow1": target = joints[2]
			"Armlow1","Brasslow1","Sleevelow1": target = joints[3]
			"Rpants1","Geometryjohndoe1": target = joints[0]
			"Lpants1","Geometryjohndoe2": target = joints[1]
			"Hacklord1x1x1x11","Meshpart9","Meshpart10","Meshpart11","Scaryarm1","Tree1","Tree2": target = joints[2]
			"Hacklord1x1x1x12","Meshpart6","Meshpart7","Meshpart8","Geometryjohndoe3","Fakearm1","1","Claw1": target = joints[3]
			"Haxxedbladel21","Haxxedblader21","Meshessword031":
				var side := 1 if key == "Haxxedbladel21" else -1
				target = joints[3 if side == 1 else 2]
				var grip := Vector3(0 if side == 1 else -.96,.96,0)
				if hack:
					target = sword_grips[1 if side > 0 else 0]
				var turn := Basis(Vector3.RIGHT,.65)*Basis(Vector3.UP,side*.46)
				local = Transform3D(turn,Vector3(side*.49,.73,.28)-turn*grip)*local
		if target != self: local.origin -= target.position
		if target in sword_grips: local.origin -= target.get_parent().position
		part.owner = null
		part.reparent(target,false)
		part.transform = local
	model.queue_free()
	if hack: make_chains()

func make_chains():
	var flare := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(.76,.43)
	var glow := ShaderMaterial.new()
	glow.shader = Shader.new()
	glow.shader.code = """shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float pulse = 0.96 + 0.04*sin(6.0*TIME);
	p.y -= 0.46*p.x;
	float halo = exp(-32.0*dot(p,p));
	float flame = sin(90.0*p.y+TIME*5.0) * sin(p.x*44.0-TIME*7.0);
	float tail = max(-p.x, 0.0);
	float dist = abs(p.y + flame*(0.012+0.08*tail)) + 0.23*tail + 0.86*max(p.x,0.0);
	float core = 1.0-smoothstep(0.047,0.072,dist+tail*0.26);
	float streak = exp(-5.0*abs(p.x)-105.0*abs(p.y));
	ALBEDO = vec3(1.0,0.012,0.0) + vec3(0.0,0.95,0.09)*core*pulse;
	ALPHA = clamp(0.85*halo + 1.25*(1.0-smoothstep(0.078,0.12,dist)) + 0.5*streak,0.0,1.0);
}"""
	quad.material = glow
	flare.name = "EyeFlare"
	flare.mesh = quad
	flare.position = Vector3(-.065,1.499,.268)
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flare)
	# Stretch a round tube into a rounded rectangle, preserving its thickness.
	var tube := TorusMesh.new()
	tube.outer_radius = .039
	tube.inner_radius = .017
	tube.rings = 16
	tube.ring_segments = 8
	var arrays := tube.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		var v := vertices[i].rotated(Vector3.UP,PI/16)
		v.x += signf(v.x)*.061
		v.z += signf(v.z)*.009
		vertices[i] = v
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in normals.size():
		normals[i] = normals[i].rotated(Vector3.UP,PI/16)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var link := ArrayMesh.new()
	link.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
	void fragment() {
		float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
		ALBEDO = vec3(0.007,0.065,0.016);
		METALLIC = 0.7;
		ROUGHNESS = 0.33;
		EMISSION = vec3(0.01,0.94,0.07)*(0.12+smoothstep(0.05,0.49,rim));
	}"""
	link.surface_set_material(0,mat)
	chains = MultiMesh.new()
	chains.transform_format = MultiMesh.TRANSFORM_3D
	chains.mesh = link
	chains.instance_count = 52
	var batch := MultiMeshInstance3D.new()
	batch.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	batch.multimesh = chains
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	for upper in [true,false]:
		var path := Curve3D.new()
		path.bake_interval = .012
		for i in 97:
			var a := TAU*i/96
			if upper:
				path.add_point(Vector3(.47*sin(a),1.43-.119*cos(a)+.155*sin(a),.368*cos(a)))
			else:
				path.add_point(Vector3(.767*sin(a),.946-.054*cos(a)-.062*sin(a),.565*cos(a)*(1.0+.48*sin(a)*sin(a))))
		loops.append(path)
	move_links()

var loops: Array[Curve3D] = []

func move_links():
	for row in 2:
		var path := loops[row]
		var length := path.get_baked_length()
		var count := 24 if row == 0 else 28
		var pitch := length/count
		var phase := elapsed*(.48 if row == 0 else -.62)
		var sway := Basis(Vector3.BACK,.065*sin(elapsed*1.7+row*PI))
		var center := Vector3.UP*(1.43 if row == 0 else .89)
		for i in count:
			var at := fposmod(i*pitch+phase,length)
			var before := path.sample_baked(fposmod(at-pitch*.5,length))
			var after := path.sample_baked(fposmod(at+pitch*.5,length))
			var tangent := (after-before).normalized()
			var outward := tangent.cross(Vector3.UP).normalized()
			var axes := Basis(tangent,outward.cross(tangent),outward)
			var twist := .32+.14*sin(TAU*3.0*at/length+elapsed)+PI*.5*(i%2)
			axes = sway*axes*Basis(Vector3.RIGHT,twist-PI*.5)
			axes.x *= pitch/.165
			var pos := center+sway*((before+after)*.5-center)
			chains.set_instance_transform(row*24+i,Transform3D(axes,pos))

func _process(delta):
	if not is_visible_in_tree(): return
	var actor = get_parent()
	for i in 4:
		if dragon:
			joints[i].rotation = actor.limbs[[1,0,3,2][i]].rotation * Vector3(-1,-1,1)
		else:
			joints[i].rotation = actor.limbs[[0,2,1,3][i]].rotation
	if not dragon:
		rotation = actor.chest.rotation
		position = actor.shell.position
		for leg in 2:
			joints[leg].position.y = .78 + actor.limbs[leg*2].position.y - .76
		return
	transform = actor.rig.transform
