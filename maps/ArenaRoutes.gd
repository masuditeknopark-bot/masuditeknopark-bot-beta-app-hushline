extends RefCounted

var navigation_map: RID

func _init(arena: Node3D):
	navigation_map = arena.get_world_3d().navigation_map
	var source := NavigationMeshSourceGeometryData3D.new()
	var mesh := NavigationMesh.new()
	mesh.cell_size = .25
	mesh.cell_height = NavigationServer3D.map_get_cell_height(navigation_map)
	mesh.agent_radius = .5
	mesh.agent_height = 2.0
	mesh.agent_max_climb = mesh.cell_height*2
	mesh.agent_max_slope = 43
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	NavigationServer3D.parse_source_geometry_data(mesh,source,arena)
	NavigationServer3D.bake_from_source_geometry_data(mesh,source)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = mesh
	arena.add_child(region)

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
