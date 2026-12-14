extends Node3D

const OUTLINE := preload("res://assets/reveal.gdshader")
var profile: Resource
var model
var goal := Vector3.ZERO
var heading := 0.0
var pace := 0.0
var height := 1.0
var swing := 1.0
var has_pose := false
var highlighted := false
var meshes: Array[Node]
var outline := ShaderMaterial.new()

func _ready():
	model = load(profile.get_meta("model")).new()
	add_child(model)
	model.dress(profile)
	meshes = model.find_children("*","MeshInstance3D",true,false)
	outline.shader = OUTLINE

func apply_pose(pose: Array):
	goal = pose[2]
	if not has_pose or position.distance_to(goal) > 3.2:
		position = goal
		has_pose = true
	heading = pose[3]
	pace = pose[4]
	height = pose[5]
	swing = pose[6]
	if highlighted != pose[7]:
		highlighted = pose[7]
		for piece in meshes:
			piece.material_overlay = outline if highlighted else null

func _process(delta: float):
	var blend := 1.0-exp(-22.0*delta)
	position = position.lerp(goal,blend)
	model.rotation.y = lerp_angle(model.rotation.y,heading,blend)
	model.scale.y = lerpf(model.scale.y,height,blend)
	model.animate(pace,delta)
	if model.has_method("pose_attack"):
		model.pose_attack(swing)
