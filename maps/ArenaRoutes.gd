extends RefCounted

var navigation_map: RID

func _init(arena: Node3D):
	navigation_map = arena.get_world_3d().navigation_map
	# Keep the cache scoped to the running game, releasing it with the root window.
	var root := arena.get_tree().root
	if not root.has_meta("hushline_navmesh"):
		root.set_meta("hushline_navmesh",{})
	var baked_meshes: Dictionary = root.get_meta("hushline_navmesh")
	var map_layout: Script = arena.get_script()
	var mesh: NavigationMesh = baked_meshes.get(map_layout)
	if mesh == null:
		mesh = bake_layout(arena)
		baked_meshes[map_layout] = mesh
	var region := NavigationRegion3D.new()
	region.navigation_mesh = mesh
	arena.add_child(region)

# Layouts are static and identical across rounds. Each world gets its own region.
func bake_layout(arena: Node3D) -> NavigationMesh:
	var source := NavigationMeshSourceGeometryData3D.new()
	var mesh := NavigationMesh.new()
	mesh.cell_size = .25
	mesh.cell_height = NavigationServer3D.map_get_cell_height(navigation_map)
	mesh.agent_radius = .5
	mesh.agent_height = 2.0
	mesh.agent_max_climb = mesh.cell_height
	mesh.agent_max_slope = 43
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	NavigationServer3D.parse_source_geometry_data(mesh,source,arena)
	NavigationServer3D.bake_from_source_geometry_data(mesh,source)
	return mesh

func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	if NavigationServer3D.map_get_iteration_id(navigation_map)==0:
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(navigation_map,from,to,true)

static func heading(path: PackedVector3Array, position: Vector3) -> Vector3:
	while not path.is_empty():
		var offset := path[0]-position
		offset.y = 0
		if offset.length_squared() >= .18*.18:
			return offset.normalized()
		path.remove_at(0)
	return Vector3.ZERO
