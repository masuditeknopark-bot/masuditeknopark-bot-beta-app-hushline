extends "res://scripts/Set.gd"

var profile := preload("res://characters/survivors/dummy.tres")
var model
var elapsed := 0.0

func _ready():
	var cam := Camera3D.new()
	cam.position = Vector3(0,1.36,4.4)
	cam.rotation.x = -.08
	cam.fov = 36
	add_child(cam)
	cam.current = true
	block(Vector3(0,-.11,0),Vector3(20,.2,15),"202934",false)
	for x in range(-6,8):
		block(Vector3(x,1.8,-3),Vector3(.96,3.6,.2),"1d333d",false)
		for i in 4:
			block(Vector3(x,2.8+i*.08,-2.88),Vector3(.57,.04,.03),"09161d",false)
		block(Vector3(x+.28,1.6,-2.86),Vector3(.09,.36,.06),"968a75",false)
	for x in [0,3]:
		block(Vector3(x,1.6,-1.7),Vector3(.055,3.2,.055),"ff7853",false,true)
		lamp(Vector3(x,1.8,-1.4),"ed4022",4)
	for i in 9:
		block(Vector3(i*.38,0,1.1),Vector3(.25,.012,.1),"de9944",false)
	lamp(Vector3(1,2.4,1.6),"ffe3af",5)
	show_character(profile)

func show_character(selection: Resource):
	profile = selection
	if is_instance_valid(model):
		model.queue_free()
	model = load(profile.get_meta("model")).new()
	add_child(model)
	model.position.x = 1.1
	model.dress(profile)
	model.signboard(Vector3(0,2.16,0),profile.resource_name)

func _process(delta):
	elapsed += delta
	model.rotation.y = -.42+sin(elapsed*.8)*.32
	model.scale.y = 1+sin(elapsed*2)*.008
