extends Node3D

const Combat := preload("res://systems/CombatSystem.gd")
const Visuals := preload("res://scripts/EffectVisuals.gd")
var profile: Resource
var heading: Vector3
var distance_left := 0.0
var victims: Dictionary = {}

func _ready():
	add_to_group("network_effect")
	set_meta("effect","wave")
	add_child(Visuals.build(&"wave"))
	rotation.y = atan2(heading.x,heading.z)
	scale.x = float(profile.get_meta("infection_radius"))/1.63
	distance_left = profile.get_meta("infection_range")

func _physics_process(delta: float):
	var start := global_position
	var travel := minf(distance_left,float(profile.get_meta("infection_speed"))*delta)
	var end := start+heading*travel
	var eye := Vector3.UP*.8
	var query := PhysicsRayQueryParameters3D.create(start+eye,end+eye,1)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		end = wall.position-eye
	var radius: float = profile.get_meta("infection_radius")
	for target in Combat.line_targets(self,start,end,radius):
		if (target.global_position-start).dot(heading) < -.3:
			continue
		var id := target.get_instance_id()
		if victims.has(id):
			continue
		victims[id] = true
		target.condition.glitch.emit(profile.get_meta("infection_glitch_duration"),.75)
		target.health.damage(profile.get_meta("infection_damage"))
	global_position = end
	distance_left -= travel
	if distance_left <= .00001 or not wall.is_empty():
		queue_free()
