extends Node3D

const Prefs := preload("res://systems/GameSettings.gd")
const Replica := preload("res://multiplayer/AvatarReplica.gd")
var hitboxes := false
var collisions := false
var online := false
var info: Label
var refresh := 0.0
var moving := {}
var red := StandardMaterial3D.new()
var cyan := StandardMaterial3D.new()

func _ready():
	hitboxes = Prefs.value("show_hitbox")
	collisions = Prefs.value("show_collision")
	if Prefs.value("show_version") or Prefs.value("show_ping"):
		var layer := CanvasLayer.new()
		layer.layer = 5
		add_child(layer)
		info = Label.new()
		layer.add_child(info)
		info.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		info.offset_left = -380
		info.offset_right = -20
		info.offset_top = 64 if Prefs.value("fps_show") and not Prefs.value("potato") else 16
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_theme_constant_override("outline_size",6)
		info.add_theme_font_size_override("font_size",16)
	if not hitboxes and not collisions:
		set_process(info != null)
		return
	for mat in [red,cyan]:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color("ff384c")
	cyan.albedo_color = Color("38dcff")
	if hitboxes: add_to_group("combat_debug")
	get_tree().node_added.connect(track)
	for node in get_parent().find_children("*","CollisionShape3D",true,false):
		track(node)

func track(node: Node):
	if not (node is CollisionShape3D or node is Replica) or not get_parent().is_ancestor_of(node): return
	if node is CollisionShape3D and node.get_parent() is StaticBody3D:
		if collisions and node.shape and not node.disabled:
			var wire := wireframe(node.shape,cyan)
			wire.visibility_range_end = 45
			wire.reparent.call_deferred(node,false)
		return
	moving[node] = []
	node.tree_exiting.connect(func(): moving.erase(node),CONNECT_ONE_SHOT)

func outline(shape: Shape3D) -> Mesh:
	var points := PackedVector3Array()
	if shape is BoxShape3D:
		var half_size: Vector3 = shape.size*.5
		for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
			for a in [-1,1]:
				for b in [-1,1]:
					var corner := Vector3(a,b,0) if axis.z else (Vector3(a,0,b) if axis.y else Vector3(0,a,b))
					points.append((corner-axis)*half_size)
					points.append((corner+axis)*half_size)
		return line_mesh(points)
	if not shape is CapsuleShape3D:
		# Godot also includes filled triangles, which obscure the arena.
		var debug_mesh := shape.get_debug_mesh()
		var lines := ArrayMesh.new()
		for i in debug_mesh.get_surface_count():
			if debug_mesh.surface_get_primitive_type(i) == Mesh.PRIMITIVE_LINES:
				lines.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,debug_mesh.surface_get_arrays(i))
		return lines
	var radius: float = shape.radius
	var half := maxf(0,shape.height*.5-radius)
	for side in [-1,1]:
		var center: Vector3 = Vector3.UP*half*side
		for i in 24:
			for j in [i,i+1]:
				points.append(center+Vector3.RIGHT.rotated(Vector3.UP,TAU*j/24)*radius)
		for axis in [Vector3.RIGHT,Vector3.FORWARD]:
			points.append(center+axis*radius*side)
			points.append(-center+axis*radius*side)
			for i in 12:
				for j in [i,i+1]:
					var angle: float = PI*j/12
					points.append(center+(axis*cos(angle)+Vector3.UP*side*sin(angle))*radius)
	return line_mesh(points)

func line_mesh(points: PackedVector3Array) -> Mesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,arrays)
	return mesh

func wireframe(shape: Shape3D, mat: Material) -> MeshInstance3D:
	var wire := MeshInstance3D.new()
	wire.mesh = outline(shape)
	wire.material_override = mat
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire)
	return wire

func ping() -> String:
	var peer = multiplayer.multiplayer_peer
	if not online or not peer is ENetMultiplayerPeer: return "Ping  •  Offline"
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED: return "Ping  —"
	if multiplayer.is_server():
		var peers := multiplayer.get_peers()
		if peers.is_empty(): return "Ping  •  Host"
		var total := 0.0
		for id in peers:
			total += peer.get_peer(id).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
		return "Ping  Ø %d ms" % roundi(total/peers.size())
	var server = peer.get_peer(1)
	return "Ping  %d ms" % server.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) if server else "Ping  —"

func _process(delta: float):
	refresh -= delta
	if info and refresh <= 0:
		refresh = .5
		var parts := PackedStringArray()
		if Prefs.value("show_ping"): parts.append(ping())
		if Prefs.value("show_version"): parts.append(ProjectSettings.get_setting("application/config/version"))
		info.text = "     ".join(parts)
	for node in moving:
		var replica := node is Replica
		var body = node if replica else node.get_parent()
		var shape: Shape3D
		var pose: Transform3D = node.global_transform
		var enabled: bool = body.is_visible_in_tree()
		var wires: Array = moving[node]
		if replica:
			if not body.model: continue
			shape = CapsuleShape3D.new() if wires.is_empty() else wires[0]
			if shape.radius != .36: shape.radius = .36
			if shape.height != body.model.scale.y*1.9: shape.height = body.model.scale.y*1.9
			pose.origin.y += shape.height*.5
			enabled = enabled and body.model.visible
		else:
			shape = node.shape
			enabled = enabled and not node.disabled and body.collision_layer != 0
		if not shape: continue
		if wires.is_empty():
			wires.append(shape)
			if shape is CapsuleShape3D: shape.changed.connect(refresh_capsule.bind(node))
			if collisions: wires.append(wireframe(shape,cyan))
			if hitboxes and (replica or body is CharacterBody3D): wires.append(wireframe(shape,red))
			node.tree_exiting.connect(func():
				for i in range(1,wires.size()): wires[i].queue_free(),CONNECT_ONE_SHOT)
		for i in range(1,wires.size()):
			var wire = wires[i]
			wire.visible = enabled
			wire.global_transform = pose
			if wire.material_override == red and collisions: wire.scale *= 1.025

func refresh_capsule(node: Node):
	if not moving.has(node): return
	var wires: Array = moving[node]
	var size := Vector2(wires[0].radius,wires[0].height)
	if node.get_meta("dev_size",Vector2.ZERO) == size: return
	node.set_meta("dev_size",size)
	var mesh := outline(wires[0])
	for i in range(1,wires.size()):
		wires[i].mesh = mesh

func sweep(start: Vector3, end: Vector3, radius: float):
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = start.distance_to(end)+2*radius
	var wire := wireframe(shape,red)
	wire.global_position = (start+end)*.5
	wire.quaternion = Quaternion(Vector3.UP,(end-start).normalized())
	expire(wire)

func melee(origin: Vector3, facing: Vector3, reach: float):
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES,red)
	var last := Vector3.ZERO
	for i in 25:
		var point := origin+facing.rotated(Vector3.UP,acos(.55)*(i/12.0-1))*reach
		lines.surface_add_vertex(last if i else origin)
		lines.surface_add_vertex(point)
		last = point
	lines.surface_add_vertex(last)
	lines.surface_add_vertex(origin)
	lines.surface_end()
	var wire := MeshInstance3D.new()
	wire.mesh = lines
	add_child(wire)
	expire(wire)

func expire(wire: Node):
	wire.create_tween().tween_callback(wire.queue_free).set_delay(.22)

# Skill boundaries are visual only. Attached effects share the source lifetime.
func skill_zone(source: Node3D, radius: float, follow := false, height := 0.0):
	var points := PackedVector3Array()
	for y in ([.12,height] if height > 0 else [.12]):
		for i in 64:
			for j in [i,i+1]:
				points.append(Vector3.RIGHT.rotated(Vector3.UP,TAU*j/64)*radius+Vector3.UP*y)
	var wire := MeshInstance3D.new()
	wire.mesh = line_mesh(points)
	wire.material_override = red
	add_child(wire)
	wire.global_position = source.global_position
	if follow:
		wire.reparent(source)
	else:
		linger(wire)

func skill_box(origin: Vector3, heading: Vector3, width: float, length: float, height: float, follow: Node3D = null):
	var box := BoxShape3D.new()
	box.size = Vector3(width,height,maxf(.05,length))
	var wire := wireframe(box,red)
	wire.global_transform = Transform3D(Basis(Vector3.UP,atan2(heading.x,heading.z)),origin+heading*length*.5+Vector3.UP*.95)
	if follow:
		wire.reparent(follow)
	else:
		linger(wire)

func skill_square(center: Vector3, width: float):
	skill_box(center-Vector3.FORWARD*width*.5,Vector3.FORWARD,width,width,1.9)

func spike(shape: ConvexPolygonShape3D, pose: Transform3D):
	var points := PackedVector3Array()
	var corners := shape.points
	for i in 3:
		points.append_array([corners[i],corners[(i+1)%3],corners[i],corners[3]])
	var wire := MeshInstance3D.new()
	wire.mesh = line_mesh(points)
	wire.material_override = red
	add_child(wire)
	wire.global_transform = pose
	linger(wire)

func linger(wire: Node):
	wire.create_tween().tween_callback(wire.queue_free).set_delay(.55)
