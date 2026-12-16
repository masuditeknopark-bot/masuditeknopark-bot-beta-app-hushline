extends "res://characters/Traveler.gd"

var badge := Label3D.new()

func _ready():
	var skin := Resource.new()
	skin.set_meta("coat","355646")
	dress(skin)
	block(Vector3(0,1.6,.268),Vector3(.42,.3,.05),"15261b",false)
	for side in [-1,1]:
		block(Vector3(.1*side,1.65,.30),Vector3(.09,.05,.025),"b7ff40",false,true)
	block(Vector3(0,1.53,.30),Vector3(.17,.035,.02),"5cca59",false,true)
	badge.position.y = 2.15
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.modulate = Color("abff73")
	badge.pixel_size = .005
	add_child(badge)

func set_hp(value: int):
	badge.text = "ENTITY4   %d HP" % value

func animate(speed: float,delta: float):
	super.animate(speed,delta)
	for i in [1,3]:
		limbs[i].rotation.x = -1.45+sin(phase)*.1
