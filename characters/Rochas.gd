extends "res://characters/Traveler.gd"

const Visual := preload("res://scripts/RochasVisual.gd")
var shell: Node3D
var stride := 0.0
var tilt := 0.0

func dress(_profile: Resource):
	shell = Visual.fit_model(preload("res://assets/rochas313_parasite.glb"),Vector3(0,2.15,0))
	add_child(shell)
	for i in 4:
		var joint := Node3D.new()
		add_child(joint)
		limbs.append(joint)

func animate(speed: float, delta: float):
	stride = fposmod(stride+delta*(2.4+speed*1.9),TAU)
	var moving := clampf(speed/6.5,0.0,1.0)
	shell.position.y = sin(stride)*lerpf(.018,.07,moving)
	tilt = -.11*moving
	shell.rotation.x = tilt
	shell.rotation.z = sin(stride)*lerpf(.022,.075,moving)

func pose_attack(progress: float):
	shell.rotation.x = tilt-.34*sin(clampf(progress,0.0,1.0)*PI)

func animate_idle_preview(delta: float):
	animate(0.0,delta)
