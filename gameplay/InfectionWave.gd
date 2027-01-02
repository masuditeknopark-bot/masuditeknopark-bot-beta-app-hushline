extends Node3D

const Visuals := preload("res://scripts/EffectVisuals.gd")
const House := preload("res://maps/NewGlassHouses.gd")
var profile: Resource
var heading: Vector3
var hacklord := false
var victims := {}

func _ready():
	add_to_group("network_effect")
	var kind := "hack_wave" if hacklord else "wave"
	set_meta("effect",kind)
	add_child(Visuals.build(kind))
	rotation.y = atan2(heading.x,heading.z)
	scale.x = float(profile.get_meta("infection_radius"))/1.63
	scale.y = .48
	get_tree().call_group("combat_debug","skill_box",global_position,heading,2*float(profile.get_meta("infection_radius")),.12,1.0,self)

func _physics_process(delta: float):
	var travel := float(profile.get_meta("infection_speed"))*delta
	var radius: float = profile.get_meta("infection_radius")
	# Sweep the wavefront between its current and next position.
	for target in get_tree().get_nodes_in_group("survivor_target"):
		var id := target.get_instance_id()
		if victims.has(id):
			continue
		var offset: Vector3 = target.global_position-global_position
		var along := offset.dot(heading)
		var body: float = target.capsule.radius
		if along < -body or along > travel+body or absf(offset.dot(heading.cross(Vector3.UP)))>radius+body:
			continue
		victims[id] = true
		target.condition.glitch.emit(profile.get_meta("infection_glitch_duration"),.75)
		target.health.damage(profile.get_meta("infection_damage"),true)
	global_position += heading*travel
	# Retire only once the entire front has left the playable rectangle.
	if absf(position.x)>House.SIZE.x*.5+radius or absf(position.z)>House.SIZE.y*.5+radius:
		queue_free()
