extends Node3D

const DURATION := 3.0

static func spawn(parent: Node, profile: Resource, pose: Transform3D) -> Node3D:
	var doll = load("res://gameplay/SurvivorRagdoll.gd").new()
	parent.add_child(doll)
	doll.global_transform = pose.orthonormalized()
	doll.build(profile)
	return doll

func build(profile: Resource):
	var model = load(profile.get_meta("model")).new()
	add_child(model)
	model.dress(profile)
	var limbs: Array = model.limbs.duplicate()
	var torso := body(Vector3(0,1.1,0),Vector3(.58,.78,.38))
	model.reparent(torso,true)
	for limb in limbs:
		var pivot_at: Vector3 = to_local(limb.global_position)
		var part := body(pivot_at-Vector3.UP*.22,Vector3(.25,.48,.26))
		part.add_collision_exception_with(torso)
		limb.reparent(part,true)
		var joint := PinJoint3D.new()
		joint.position = pivot_at
		add_child(joint)
		joint.node_a = joint.get_path_to(torso)
		joint.node_b = joint.get_path_to(part)
	torso.apply_impulse(-global_basis.z*1.2,Vector3.UP*.35)
	get_tree().create_timer(DURATION).timeout.connect(queue_free)

func body(at: Vector3, size: Vector3) -> RigidBody3D:
	var piece := RigidBody3D.new()
	piece.position = at
	piece.collision_layer = 0
	piece.collision_mask = 1
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	piece.add_child(collider)
	add_child(piece)
	return piece

static func red_screen(viewport: Viewport):
	var layer := CanvasLayer.new()
	layer.layer = 100
	viewport.add_child(layer)
	var tint := ColorRect.new()
	layer.add_child(tint)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint.color = Color(.31,.008,.025,.74)
	var fade := layer.create_tween()
	fade.tween_interval(1.5)
	fade.tween_property(tint,"color:a",0.0,1.5)
	fade.tween_callback(layer.queue_free)
