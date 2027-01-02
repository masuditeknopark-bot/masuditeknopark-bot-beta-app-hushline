extends "res://characters/Traveler.gd"

var default_skin := true

func apply_skin(index: int):
	default_skin = index == 0
	super.apply_skin(index)

const MODEL := preload("res://assets/milestone_4_noob.glb")
const Rig := preload("res://characters/MilestoneModel.gd")

func dress(_profile: Resource):
	for side in [-1, 1]:
		for arm in [false, true]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side * (.54 if arm else .18), 1.4 if arm else .72, 0)
			add_child(pivot)
			limbs.append(pivot)
	rig_survivor()
	var model := MODEL.instantiate()
	add_child(model)
	var mount := Transform3D(Basis(Vector3.UP, PI/2) * 36.0, Vector3.UP * 1.08)
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var joint := torso_pivot
		match mesh.name.get_slice("_", 0):
			"Milestone100noob2": joint = limbs[0]
			"Milestone100noob3", "Hleft1": joint = limbs[1]
			"Milestone100noob4": joint = limbs[2]
			"Milestone100noob5", "Hright1": joint = limbs[3]
			"Milestone100noob6", "Cap1", "Crown1", "Headphones1", "Shades1": joint = neck_pivot
		var rest := mount * Rig.relative_transform(mesh, self)
		mesh.owner = null
		mesh.reparent(joint, false)
		mesh.transform = Rig.relative_transform(joint, self).affine_inverse() * rest
	model.free()
	register_outfit("res://assets/sixer.glb")
	animate(0, 0)

func animate(speed: float, delta: float):
	pace = lerpf(pace, minf(speed, 10.0), 1.0-exp(-13.0*delta))
	gait_mix = smoothstep(0, 3.6, pace)
	var sprint := smoothstep(3.6, 9.9, pace)
	phase = fposmod(phase + delta*(4.6 + pace*1.03), TAU)
	breathing = fposmod(breathing + delta*2.1, TAU*3)
	var idle := 1.0-gait_mix
	var glance := sin(breathing/3)*idle
	var step := sin(phase)*gait_mix
	var transfer := cos(phase)*gait_mix
	var dip := step*step*lerpf(.045, .088, sprint)
	var sway := .035*glance + .045*transfer
	torso_pivot.position = Vector3(sway, .76+.016*sin(breathing)*idle-dip, 0)
	torso_pivot.rotation = Vector3(.04+.25*sprint, .22*step+.09*glance, .06*transfer-.04*glance)
	neck_pivot.rotation = Vector3(-.2*sprint+.04*sin(breathing-.6), .28*glance-.17*step, -.06*transfer+.05*glance)
	for i in [0, 2]:
		var side := 1.0 if i == 0 else -1.0
		var lift := maxf(0, -side*transfer)
		limbs[i].position.y = .72-dip+lift*lift*lerpf(.09,.16,sprint)
		limbs[i].rotation.x = side*step*lerpf(.49,.88,sprint)
		var pump := -side*sin(phase-.28)*gait_mix
		limbs[i+1].rotation = Vector3(-.12-.22*sprint+pump*(.48+.47*sprint)+.07*glance, -.13*step, -side*(.13+.11*sprint+.03*sin(breathing)))
