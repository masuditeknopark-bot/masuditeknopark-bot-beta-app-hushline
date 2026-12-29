extends Node3D

var joints: Array[Node3D] = []
var arm_angle := 0.0

func setup():
	var model = load("res://assets/traffic_azure.glb").instantiate()
	add_child(model)
	for offset in [Vector3(-.5,2,0),Vector3(.5,2,0),Vector3(-1.5,3.8,0),Vector3(1.5,3.8,0),Vector3(-.53,2.5,-.52),Vector3(.53,2.5,-.52),Vector3(-.53,3.5,-.52),Vector3(.53,3.5,-.52)]:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = offset*.32
		joints.append(pivot)
	var mount := Transform3D(Basis(Vector3.UP,PI/2)*32,Vector3.UP*.98)
	for part in model.find_children("*","MeshInstance3D",true,false):
		var local := mount * preload("res://characters/MilestoneModel.gd").relative_transform(part,self)
		var target: Node3D = self
		match part.name.get_slice("_",0):
			"Cube0061","Cube0071": target = joints[0]
			"Cube0081","Cube0091": target = joints[1]
			"Arm0021","Cube0041","Cube0151": target = joints[2]
			"Arm0011","Cube0021","Cube0121": target = joints[3]
			"Fan0","Fan1","Fan2","Fan3": target = joints[4+int(part.name.get_slice("_",0).right(1))]
		if target != self: local.origin -= target.position
		part.owner = null
		part.reparent(target,false)
		part.transform = local
	model.free()

func pose(stride: float, clock: float, reach: float, run: float):
	for i in 4:
		var amplitude := lerpf(.4,.59,run) if i<2 else lerpf(.26,.44,run)
		joints[i].rotation.x = stride*amplitude*(1 if i in [0,3] else -1)*(1.0-reach)
	arm_angle = joints[3].rotation.x
	for i in 4:
		var side := -1.0 if i%2==0 else 1.0
		var wave := sin(clock*1.8+i*1.7)
		var spread := lerpf(1.03-.32*run,2.73,reach)+.07*wave
		var tilt := (.31 if i>=2 else -.08)+.055*wave
		joints[4+i].rotation = Vector3(tilt,-side*spread,0)
		joints[4+i].scale.z = lerpf(.72,1.12,reach)

func swing(amount: float):
	joints[3].rotation.x = arm_angle+amount
