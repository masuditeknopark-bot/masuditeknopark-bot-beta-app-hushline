extends "res://characters/Dummy.gd"

func dress(profile: Resource):
	super.dress(profile)
	var blade := block(Vector3(.08,-.88,.15),Vector3(.1,.76,.065),"b9d0d2",false)
	blade.reparent(limbs[3],false)
	var guard := block(Vector3(.08,-.55,.15),Vector3(.29,.065,.12),"c48760",false)
	guard.reparent(limbs[3],false)
	block(Vector3(0,1.36,.21),Vector3(.65,.095,.08),"c48760",false)

func pose_attack(progress: float):
	limbs[3].rotation.x -= sin(progress*PI)*1.7
	limbs[3].rotation.z = sin(progress*PI)*.55
