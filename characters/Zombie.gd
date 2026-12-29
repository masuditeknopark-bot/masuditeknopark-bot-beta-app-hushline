extends "res://characters/Traveler.gd"

var hacklord := false
var badge := Label3D.new()

func _ready():
	if hacklord:
		build_hacklord()
	else:
		build_default()
	badge.position.y = 2.15
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.modulate = Color("abff73")
	badge.pixel_size = .005
	add_child(badge)

func build_default():
	var skin := Resource.new()
	skin.set_meta("coat","355646")
	dress(skin)
	block(Vector3(0,1.6,.268),Vector3(.42,.3,.05),"15261b",false)
	for side in [-1,1]:
		block(Vector3(.1*side,1.65,.30),Vector3(.09,.05,.025),"b7ff40",false,true)
	block(Vector3(0,1.53,.30),Vector3(.17,.035,.02),"5cca59",false,true)

func set_hp(value: int):
	badge.text = "ENTITY4   %d HP" % value

func animate(speed: float,delta: float):
	super.animate(speed,delta)
	for i in [1,3]:
		if hacklord:
			limbs[i].rotation.x = .91+sin(phase+i)*.23
		else:
			limbs[i].rotation.x = -1.45+sin(phase)*.1

func build_hacklord():
	block(Vector3(0,1.1,0),Vector3(.66,.71,.39),"174524",false)
	for side in [-1,1]:
		for arm in [false,true]:
			var joint := Node3D.new()
			joint.position = Vector3(side*(.48 if arm else .17),1.35 if arm else .76,0)
			add_child(joint)
			var piece := block(Vector3(0,-.31,0),Vector3(.31,.74,.34),"0c151b",false)
			piece.reparent(joint,false)
			limbs.append(joint)
	var hood := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.radial_segments = 9
	cone.top_radius = .08
	cone.bottom_radius = .39
	cone.height = .69
	hood.mesh = cone
	hood.position = Vector3(0,1.72,-.13)
	hood.rotation.x = -.32
	hood.material_override = materials["0c151bfalse"]
	add_child(hood)
	var glitch := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(.78,.64)
	glitch.mesh = panel
	glitch.position = Vector3(0,1.49,.405)
	glitch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/MinionGlitch.gdshader")
	glitch.material_override = material
	add_child(glitch)
	rig_survivor()
