extends Node3D

const Effects := preload("res://scripts/SurvivorEffects.gd")
const Combat := preload("res://systems/CombatSystem.gd")
const FLIGHT := .6
var profile: Resource
var forward: Vector3
var elapsed := 0.0
var landed := false
var visual: Node3D
var pulses := 0

func _ready():
	visual = Effects.spawn(self,&"elixir")
	visual.global_position = global_position+Vector3.UP*1.3

func _physics_process(delta: float):
	elapsed += delta
	if not landed:
		fly()
		return
	if elapsed >= pulses and pulses < int(profile.get_meta("heal_pulses")):
		pulse()
	if elapsed >= float(profile.get_meta("heal_pulses")):
		visual.queue_free()
		queue_free()

func fly():
	var t := elapsed/FLIGHT
	var height := 1.3*(1.0-t)+4.0*t*(1.0-t)
	var next := global_position+forward*float(profile.get_meta("throw_distance"))*t+Vector3.UP*height
	var query := PhysicsRayQueryParameters3D.create(visual.global_position,next,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() and t < 1.6:
		visual.global_position = next
		visual.rotation.z = TAU*t
		return
	var contact := next
	if not hit.is_empty():
		contact = hit.position+hit.normal*.08
	# A wall intercepts a throw. Set the dome on the floor on the near side.
	var down := PhysicsRayQueryParameters3D.create(contact,contact+Vector3.DOWN*8,1)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(down)
	if not floor_hit.is_empty():
		contact = floor_hit.position
	global_position = contact
	visual.queue_free()
	visual = Effects.spawn(self,&"medicated")
	visual.global_position = global_position
	visual.scale = Vector3.ONE*float(profile.get_meta("heal_radius"))
	landed = true
	elapsed = 0
	pulse()

func pulse():
	pulses += 1
	var radius: float = profile.get_meta("heal_radius")
	get_tree().call_group("combat_debug","skill_zone",self,radius)
	for survivor in get_tree().get_nodes_in_group("survivor_target"):
		var offset: Vector3 = survivor.global_position-global_position
		if offset.y < -.4 or offset.length_squared() > radius*radius:
			continue
		if Combat.clear_path(get_world_3d(),global_position,survivor.global_position):
			survivor.health.heal(profile.get_meta("heal_amount"))
