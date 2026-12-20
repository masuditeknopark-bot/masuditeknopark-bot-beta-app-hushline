extends "res://characters/Traveler.gd"

func dress(profile: Resource):
	build_body(profile)
	rig_survivor()

func build_body(profile: Resource):
	var tint: String = profile.get_meta("coat")
	block(Vector3(0,1.115,0),Vector3(.74,.73,.37),tint,false)
	var head := block(Vector3(0,1.695,0),Vector3(.42,.42,.42),tint,false)
	# Round the edges by projecting the outer vertices onto a smaller core.
	var cube := head.mesh as BoxMesh
	cube.subdivide_width = 11
	cube.subdivide_height = 11
	cube.subdivide_depth = 11
	var arrays := cube.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		var core := points[i].clampf(-.125,.125)
		normals[i] = (points[i]-core).normalized()
		points[i] = core + normals[i]*.085
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var rounded := ArrayMesh.new()
	rounded.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	head.mesh = rounded
	for side in [-1,1]:
		block(Vector3(side*.045,1.78,.211),Vector3(.024,.059,.009),"10141f",false)
		for arm in [false,true]:
			var joint := Node3D.new()
			joint.position = Vector3(side*(.563 if arm else .19),1.48 if arm else .74,0)
			add_child(joint)
			var part := block(Vector3(0,-.369,0),Vector3(.36,.736,.37),tint,false)
			part.reparent(joint,false)
			limbs.append(joint)
	for i in range(-6,7):
		var x := i*.012
		var stroke := block(Vector3(x,1.58+9*x*x,.212),Vector3(.023,.019,.01),"10141f",false)
		stroke.rotation.z = atan(18*x)
