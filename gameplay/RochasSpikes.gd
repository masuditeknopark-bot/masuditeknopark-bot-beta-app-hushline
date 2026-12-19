extends MultiMeshInstance3D

const COUNT := 255
const STEP := 60.0/COUNT
const SPIKE_RADIUS := 2.5
const KNOCKBACK := 3.0
const SPIKE_HEIGHT := 255.0
var owner_fighter: Node3D
var positions := PackedVector3Array()
var hit_survivors: Dictionary = {}
var cursor := Vector3.ZERO
var carry := 0.0
var hold := 1.15

func _ready():
	var spike := CylinderMesh.new()
	spike.bottom_radius = SPIKE_RADIUS
	spike.top_radius = 0.0
	spike.height = SPIKE_HEIGHT
	spike.radial_segments = 5
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color("885438")
	spike.material = bark
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = spike
	multimesh.instance_count = COUNT
	multimesh.visible_instance_count = 0

func show_positions(points: PackedVector3Array):
	var count := mini(points.size(),COUNT)
	for i in range(multimesh.visible_instance_count,count):
		multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]+Vector3.UP*SPIKE_HEIGHT*.5))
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
	var survivors := get_tree().get_nodes_in_group("survivor_target")
	while carry >= STEP and positions.size()<COUNT:
		carry -= STEP
		cursor += forward*STEP
		positions.append(cursor)
		for survivor in survivors:
			var id := survivor.get_instance_id()
			if hit_survivors.has(id):
				continue
			var offset: Vector3 = survivor.global_position-cursor
			var width := SPIKE_RADIUS*(1.0-clampf(offset.y/SPIKE_HEIGHT,0.0,1.0))
			if survivor.health.current>0 and offset.y>=-.3 and offset.y<SPIKE_HEIGHT and Vector2(offset.x,offset.z).length_squared()<width*width:
				var before: int = survivor.health.current
				survivor.health.damage(25,true)
				if survivor.health.current < before:
					hit_survivors[id] = true
					if survivor.health.current > 0:
						survivor.move_and_collide(forward*KNOCKBACK)
						survivor.reset_physics_interpolation()
	show_positions(positions)
