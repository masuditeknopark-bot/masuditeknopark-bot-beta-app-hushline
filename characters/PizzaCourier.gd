extends MeshInstance3D

# Both minions share a single static mesh, split into lit armour and luminous eyes/horns.
func _ready():
	var root := get_tree().root
	var shared_mesh: ArrayMesh = root.get_meta("pizza_mesh",null) if root.has_meta("pizza_mesh") else null
	if not shared_mesh:
		shared_mesh = ArrayMesh.new()
		root.set_meta("pizza_mesh",shared_mesh)
		var lit := SurfaceTool.new()
		var glow := SurfaceTool.new()
		for surface in [lit,glow]:
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		box(lit,Vector3(0,.31,0),Vector3(.39,.32,.32),"590b21")
		box(lit,Vector3(0,.58,0),Vector3(.42,.32,.35),"270f21")
		box(lit,Vector3(0,.73,.065),Vector3(.48,.075,.54),"d01828")
		for side in [-1,1]:
			box(lit,Vector3(side*.115,.1,0),Vector3(.19,.2,.32),"170e19")
			box(glow,Vector3(side*.19,.79,-.04),Vector3(.066,.2,.09),"ec1728",Basis(Vector3.BACK,-side*.32))
			box(glow,Vector3(side*.089,.607,.18),Vector3(.112,.047,.023),"ffceb7",Basis(Vector3.BACK,side*.23))
			box(lit,Vector3(side*.23,.35,.12),Vector3(.115,.14,.45),"ed1325")
		box(lit,Vector3(0,.412,.295),Vector3(.45,.135,.33),"a43726")
		for i in 2:
			box(lit,Vector3(0,.394+.064*i,.295),Vector3(.48,.049,.34),"ffc68a")
		box(lit,Vector3(0,.49,.29),Vector3(.17,.02,.17),"dc1826",Basis(Vector3.UP,PI/4.0))
		for surface in [lit,glow]:
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if surface==glow else BaseMaterial3D.SHADING_MODE_PER_VERTEX
			surface.set_material(mat)
			surface.index()
			surface.commit(shared_mesh)
	mesh = shared_mesh

static func box(surface: SurfaceTool, p: Vector3, size: Vector3, tint: String, basis := Basis.IDENTITY):
	var arrays := BoxMesh.new().get_mesh_arrays()
	surface.set_color(Color(tint))
	for i in arrays[Mesh.ARRAY_INDEX]:
		surface.set_normal(basis*arrays[Mesh.ARRAY_NORMAL][i])
		surface.add_vertex(p+basis*(arrays[Mesh.ARRAY_VERTEX][i]*size))
