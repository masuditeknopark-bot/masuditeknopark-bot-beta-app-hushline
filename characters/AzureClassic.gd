extends Node3D

var rig: Skeleton3D
var axes := {}
var limbs: Array[int] = []
var roots: Array[int] = []

func setup():
	var model := preload("res://assets/azure_classic.glb").instantiate() as Node3D
	add_child(model)
	model.rotation.y = PI
	model.scale = Vector3.ONE * (2.05 / 7.033)
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	for bone in ["Left Leg_059","Right Leg_064","Left Arm_056","Right Arm_061"]:
		limbs.append(rig.find_bone(bone))
	for bone in ["Bottom.R_04","Top.R_011","Bottom.L_019","Top.L_027"]:
		roots.append(rig.find_bone(bone))
	for i in rig.get_bone_count():
		var parent := rig.get_bone_parent(i)
		if parent >= 0:
			axes[i] = (model.global_basis.inverse() * rig.global_basis * rig.get_bone_global_rest(parent).basis).orthonormalized().inverse()
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.extra_cull_margin = 3.0

func turn(i: int, axis: Vector3, angle: float):
	var rotation := Quaternion((axes[i]*axis).normalized(),angle)
	rig.set_bone_pose_rotation(i,rotation*rig.get_bone_rest(i).basis.get_rotation_quaternion())

func pose(stride: float, clock: float, reach: float, run: float):
	for i in 4:
		var side := 1.0 if i < 2 else -1.0
		var amplitude := lerpf(.4,.59,run) if i<2 else lerpf(.26,.44,run)
		var angle := stride*amplitude*(1 if i in [0,3] else -1)*(1.0-reach)
		if i == 3:
			arm_angle = angle
		turn(limbs[i],Vector3.RIGHT,angle)
		var base := roots[i]
		turn(base,Vector3.UP,side*lerpf(.84-.23*run,2.74,reach))
		for j in range(1,8):
			var bend := sin(clock*1.6+i+j*.68)*.07
			if j == 1:
				bend += (.16 if i%2==0 else -.19)*(1.0-reach)
			turn(base+j,Vector3.RIGHT,bend)

var arm_angle := 0.0

func swing(amount: float):
	turn(limbs[3],Vector3.RIGHT,arm_angle+amount)
