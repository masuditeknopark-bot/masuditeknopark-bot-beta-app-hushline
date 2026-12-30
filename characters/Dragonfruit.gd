extends "res://characters/Traveler.gd"

var wave_left := 0.0
const MODEL := preload("res://assets/1x4_milestone_4.glb")
var rig := Node3D.new()
var cape: Node3D
var gait := 0.0
var breath := 0.0
var moving := 0.0
var sprint := 0.0
var arm_pitch := 0.0

func dress(_profile: Resource):
	add_child(rig)
	# The source faces -Z and uses centimetres, with the feet at Y ≈ -3.03.
	var mount := Node3D.new()
	rig.add_child(mount)
	mount.rotation.y = PI
	mount.scale = Vector3.ONE*29.0
	mount.position.y = .879
	var model := MODEL.instantiate() as Node3D
	mount.add_child(model)
	var left_leg := pivot(model,"LeftLeg1",Vector3(-.5,-1,0),[])
	var right_leg := pivot(model,"RightLeg1",Vector3(.5,-1,0),[])
	var left_arm := pivot(model,"LeftArm1",Vector3(-1.27,.78,0),["Leftshouldercloth1","LeftSpikes1"])
	var right_arm := pivot(model,"RightArm1",Vector3(1.27,.78,0),["Rightshouldercloth1","RightSpikes1"])
	limbs.assign([left_leg,right_leg,left_arm,right_arm])
	cape = pivot(model,"Cape1",Vector3(0,.65,.58),[])
	fit_sword(model,"Haxxedbladel21",left_arm,Vector3(-.25,-1.7,-.16),Vector3(-.48,.78,.42))
	fit_sword(model,"Haxxedblader21",right_arm,Vector3(.25,-1.7,-.16),Vector3(.56,-.56,-.61))
	animate(0.0,0.0)

func pivot(model: Node3D, primary: String, at: Vector3, extras: Array) -> Node3D:
	var part := model.find_child(primary,true,false) as Node3D
	var holder := Node3D.new()
	part.get_parent().add_child(holder)
	holder.position = at
	for name in [primary]+extras:
		var piece := model.find_child(name,true,false) as Node3D
		if piece:
			piece.reparent(holder,false)
			piece.position -= at
	return holder

func fit_sword(model: Node3D, name: String, arm: Node3D, wrist: Vector3, direction: Vector3):
	var blade := model.find_child(name,true,false) as Node3D
	blade.reparent(arm,false)
	# The blade geometry is offset from the exported origin. Place the grip on the wrist.
	var orientation := Basis(Quaternion(Vector3.FORWARD,direction.normalized())).scaled(Vector3.ONE*.82)
	var grip := Vector3(4.02,0,3.65)
	blade.transform = Transform3D(orientation,wrist-orientation*grip)

func animate(speed: float, delta: float):
	moving = move_toward(moving,clampf(speed/3.85,0.0,1.0),delta*5.0)
	sprint = move_toward(sprint,smoothstep(3.85,6.55,speed),delta*5.0)
	gait = fposmod(gait+(4.0+moving*4.0+sprint*5.1)*delta,TAU)
	breath = fposmod(breath+delta*2.5,TAU)
	var step := sin(gait)*moving
	var idle := sin(breath)*(1.0-moving)
	rig.position.y = .014*idle-step*step*lerpf(.022,.055,sprint)
	rig.position.x = .024*cos(gait)*moving
	rig.rotation.x = -.035*moving-.13*sprint
	rig.rotation.z = .048*step+.012*idle
	rig.rotation.y = .12*step+.035*sin(breath)
	limbs[0].rotation.x = step*lerpf(.37,.65,sprint)
	limbs[1].rotation.x = -limbs[0].rotation.x
	var swing := sin(gait-.24)*moving*lerpf(.24,.43,sprint)
	limbs[2].rotation.x = -.10-swing+.035*idle
	arm_pitch = .10+swing-.035*idle
	limbs[3].rotation.x = arm_pitch
	limbs[3].rotation.y = -.12*step
	limbs[3].rotation.z = .10+.09*sprint+.025*idle
	cape.rotation.x = .19*sprint+.045*sin(breath)+.095*sin(gait-.55)*moving

func pose_attack(progress: float):
	if get_meta("hacklord",false):
		alternates[3].action = progress
		return
	var time := clampf(progress,0.0,1.0)
	var swing := strike_weight(time)
	var windup := smoothstep(0,.2,time)*(1.0-smoothstep(.2,.375,time))
	rig.rotation.y += .36*windup-.42*swing
	limbs[2].rotation.x += .48*windup-.32*swing
	var sweep := smoothstep(.16,.46,time)
	limbs[3].rotation.x = arm_pitch+swing*1.45
	limbs[3].rotation.y = lerpf(-.66,.85,sweep)*swing
	limbs[3].rotation.z = -.35*swing

func animate_idle_preview(delta: float):
	animate(0.0,delta)
	if wave_left > 0.0:
		wave_left = maxf(0.0,wave_left-delta)
		var weight := sin(wave_left/1.2*PI)
		limbs[3].rotation.x += 2.0*weight
		limbs[3].rotation.z = .42*weight*sin(wave_left*22.0)

func preview_wave():
	wave_left = 1.2

var alternates := {}
var classic_model: Node3D
var classic_rig: Skeleton3D
var classic_bones: Array[int] = []

func _process(_delta: float):
	if not classic_model or not classic_model.visible:
		return
	classic_model.transform = rig.transform.rotated_local(Vector3.UP,PI)
	for i in 4:
		var bone := classic_bones[i]
		var rest := classic_rig.get_bone_rest(bone).basis.get_rotation_quaternion()
		classic_rig.set_bone_pose_rotation(bone,limbs[i].quaternion * rest)

func apply_skin(index: int):
	set_meta("hacklord", index == 3)
	rig.visible = index < 3
	if index == 4 and not classic_model:
		classic_model = load("res://assets/classic1x.glb").instantiate()
		add_child(classic_model)
		classic_rig = classic_model.find_children("*","Skeleton3D",true,false)[0]
		for bone in ["Left Leg_02_15","Right Leg_04_19","Left Arm_01_13","Right Arm_03_17"]:
			classic_bones.append(classic_rig.find_bone(bone))
	if classic_model:
		classic_model.visible = index == 4
		_process(0)
	if index in [3,5,6] and not alternates.has(index):
		var outfit = preload("res://characters/Hacklord.gd").new() if index == 3 else preload("res://characters/LinkedSkin.gd").new()
		add_child(outfit)
		outfit.build(index == 3,false,{5:"opera_gx_1x1x1x1_digital_rider",6:"toon_1x1x1x1"}.get(index,""))
		alternates[index] = outfit
	for id in alternates:
		alternates[id].visible = index == id
	super.apply_skin(0 if index >= 3 else index)
