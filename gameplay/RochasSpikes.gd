extends MultiMeshInstance3D

const COUNT := 255
const STEP := 60.0/COUNT
var owner_fighter: Node3D
var positions := PackedVector3Array()
var cursor := Vector3.ZERO
var carry := 0.0
var hold := 1.15

func _ready():
	var spike := CylinderMesh.new()
	spike.bottom_radius = .15
	spike.top_radius = 0.0
	spike.height = 1.25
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
		var height := .58+float(i%5)*.12
		multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(1,height,1)),points[i]+Vector3.UP*.625*height))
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
			if survivor.health.current>0 and survivor.global_position.distance_squared_to(cursor)<.48*.48:
				survivor.health.damage(owner_fighter.strength_damage(15),true)
	show_positions(positions)
