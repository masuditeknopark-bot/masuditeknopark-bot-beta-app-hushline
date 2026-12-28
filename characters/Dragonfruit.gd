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
	rig.position.y = .014*idle+step*step*lerpf(.025,.048,sprint)
	rig.rotation.x = -.11*sprint
	rig.rotation.z = .03*step
	rig.rotation.y = .12*step+.035*sin(breath)
	limbs[0].rotation.x = step*lerpf(.37,.65,sprint)
	limbs[1].rotation.x = -limbs[0].rotation.x
	limbs[2].rotation.x = -.10-step*.22+.035*idle
	arm_pitch = .10+step*.23-.035*idle
	limbs[3].rotation.x = arm_pitch
	limbs[3].rotation.y = 0.0
	limbs[3].rotation.z = 0.0
	cape.rotation.x = .11*sprint+.045*sin(breath)+.095*step

func pose_attack(progress: float):
	var time := clampf(progress,0.0,1.0)
	var swing := sin(time*PI)
	rig.rotation.y += .42*sin(time*TAU)
	var sweep := smoothstep(.18,.64,time)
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

var alternate: Node3D

func apply_skin(index: int):
	rig.visible = index != 3
	if index == 3 and not alternate:
		alternate = preload("res://characters/LinkedSkin.gd").new()
		add_child(alternate)
		alternate.build(true)
	if alternate: alternate.visible = index == 3
	super.apply_skin(0 if index == 3 else index)
