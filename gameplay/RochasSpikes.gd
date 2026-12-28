extends MultiMeshInstance3D

const COUNT := 50
const REACH := COUNT * 1.0
# Keep the first solid spike clear of the caster, inside the total reach.
const FIRST := 4.0
const STEP := (REACH-FIRST)/(COUNT-1)
const SPIKE_RADIUS := 5.0/sqrt(3.0)
const KNOCKBACK := 10.0
const SPIKE_HEIGHT := 255.0
var owner_fighter: Node3D
var positions := PackedVector3Array()
var hit_survivors: Dictionary = {}
var cursor := Vector3.ZERO
var carry := 0.0
var hold := 1.15
var barrier := StaticBody3D.new()
var spike_shape: ConvexPolygonShape3D

func _ready():
	var points := PackedVector3Array()
	for i in 3:
		points.append(Vector3(SPIKE_RADIUS,0,0).rotated(Vector3.UP,TAU*i/3.0)-Vector3.UP*SPIKE_HEIGHT*.5)
	points.append(Vector3.UP*SPIKE_HEIGHT*.5)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in [0,2,1,0,1,3,1,2,3,2,0,3]:
		surface.add_vertex(points[index])
	surface.generate_normals()
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color("885438")
	bark.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(bark)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = surface.commit()
	multimesh.instance_count = COUNT
	multimesh.visible_instance_count = 0
	spike_shape = ConvexPolygonShape3D.new()
	spike_shape.points = points
	barrier.collision_mask = 0
	add_child(barrier)

func show_positions(points: PackedVector3Array):
	var count := mini(points.size(),COUNT)
	for i in range(multimesh.visible_instance_count,count):
		var center := points[i]+Vector3.UP*SPIKE_HEIGHT*.5
		multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,center))
		var collider := CollisionShape3D.new()
		collider.shape = spike_shape
		collider.position = center
		barrier.add_child(collider)
	multimesh.visible_instance_count = count

func _physics_process(delta: float):
	if not has_meta("effect"):
		return
	if positions.size() >= COUNT:
		hold -= delta
		if hold <= 0.0:
			queue_free()
		return
	if not is_instance_valid(owner_fighter) or not owner_fighter.alive:
		queue_free()
		return
	carry += 35.0*delta
	var forward := Vector3.FORWARD.rotated(Vector3.UP,owner_fighter.pivot.rotation.y)
	while carry >= STEP and positions.size()<COUNT:
		carry -= STEP
		cursor += forward*(FIRST if positions.is_empty() else STEP)
		positions.append(cursor)
		hit_at(cursor,forward)
	show_positions(positions)

func hit_at(point: Vector3, forward: Vector3):
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = spike_shape
	query.transform = Transform3D(Basis.IDENTITY,point+Vector3.UP*SPIKE_HEIGHT*.5)
	query.collision_mask = 2
	get_tree().call_group("combat_debug","spike",spike_shape,query.transform)
	for hit in get_world_3d().direct_space_state.intersect_shape(query,32):
		var survivor = hit.collider
		var id: int = hit.collider_id
		if not is_instance_valid(survivor) or not survivor.is_in_group("survivor_target") or hit_survivors.has(id):
			continue
		var before: int = survivor.health.current
		survivor.health.damage(25,true)
		if survivor.health.current >= before:
			continue
		hit_survivors[id] = true
		if survivor.health.current>0:
			var side := forward.cross(Vector3.UP)
			if side.dot(survivor.global_position-point)<0.0:
				side = -side
			survivor.move_and_collide(side*KNOCKBACK)
			survivor.reset_physics_interpolation()
