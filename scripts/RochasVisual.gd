extends RefCounted

const TREE_RADIUS := 2.0
const TREE_HEIGHT := 16.0

static func fit_model(asset: PackedScene, dimensions: Vector3) -> Node3D:
	var root := Node3D.new()
	var mount := Node3D.new()
	root.add_child(mount)
	var model := asset.instantiate() as Node3D
	mount.add_child(model)
	var bounds := mesh_bounds(model,Transform3D.IDENTITY)
	if bounds.has_volume():
		var upright := dimensions.y/bounds.size.y
		mount.scale = Vector3(
			dimensions.x/bounds.size.x if dimensions.x>0 else upright,
			upright,
			dimensions.z/bounds.size.z if dimensions.z>0 else upright)
		mount.position = -Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*mount.scale
	return root

static func mesh_bounds(node: Node, parent_transform: Transform3D) -> AABB:
	var transform := parent_transform
	if node is Node3D:
		transform *= node.transform
	var bounds := AABB()
	if node is MeshInstance3D:
		bounds = transform*(node as MeshInstance3D).get_aabb()
	for child in node.get_children():
		var child_bounds := mesh_bounds(child,transform)
		if child_bounds.has_surface():
			bounds = bounds.merge(child_bounds) if bounds.has_surface() else child_bounds
	return bounds

static func build(kind: String) -> Node3D:
	match kind:
		"rochas_tree":
			var tree := fit_model(preload("res://assets/rochas313_nosoi_tree.glb"),Vector3(TREE_RADIUS*2,TREE_HEIGHT,TREE_RADIUS*2))
			var body := StaticBody3D.new()
			var collider := CollisionShape3D.new()
			var trunk := CylinderShape3D.new()
			trunk.radius = TREE_RADIUS
			trunk.height = TREE_HEIGHT
			collider.shape = trunk
			collider.position.y = TREE_HEIGHT*.5
			body.add_child(collider)
			tree.add_child(body)
			return tree
		"rochas_spikes":
			return preload("res://gameplay/RochasSpikes.gd").new()
		"rochas_wave":
			var patch := MeshInstance3D.new()
			var disk := CylinderMesh.new()
			disk.top_radius = 7.5
			disk.bottom_radius = 7.5
			disk.height = .065
			patch.mesh = disk
			var wood := ShaderMaterial.new()
			wood.shader = preload("res://assets/rochas_wood.gdshader")
			patch.material_override = wood
			return patch
		_:
			var pulse := MeshInstance3D.new()
			var ring := TorusMesh.new()
			ring.inner_radius = .7
			ring.outer_radius = 1.05
			pulse.mesh = ring
			var tint := StandardMaterial3D.new()
			tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			tint.albedo_color = Color("b28752")
			pulse.material_override = tint
			return pulse
