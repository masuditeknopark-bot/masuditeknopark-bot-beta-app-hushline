extends Node3D

var summoner: Node

func multiplier() -> int:
	return summoner.damage_multiplier() if is_instance_valid(summoner) else 1

var heading := Vector3.FORWARD
var speed := 22.0
var ricochet := false
var bounces := 0
var remaining := 10.0
var hit := {}
var visual: Node3D

func _ready():
	add_to_group("network_effect")
	set_meta("effect","corrupt")
	visual = preload("res://scripts/EffectVisuals.gd").build(&"corrupt")
	add_child(visual)

func detonate(victim = null):
	if bounces >= 2:
		for actor in get_tree().get_nodes_in_group("survivor_target"):
			if actor == victim or actor.collider.global_position.distance_to(global_position) <= 1.4:
				actor.health.ignite(3,2*multiplier())
	queue_free()

func _physics_process(delta: float):
	remaining -= delta
	if remaining <= 0:
		queue_free()
		return
	rotate_y(delta*8)
	var start := global_position
	var end := start+heading*speed*delta
	var wall := {}
	if ricochet:
		wall = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,end,1))
		if wall:
			end = wall.position
	var offset := Vector3.UP*.85
	for target in preload("res://systems/CombatSystem.gd").line_targets(self,start-offset,end-offset,.25,"survivor_target",not ricochet):
		if hit.has(target): continue
		hit[target] = true
		target.health.damage(15*multiplier(),true)
		target.condition.slow_for(4,.9)
		target.reveal(10)
		if ricochet:
			global_position = Geometry3D.get_closest_point_to_segment(target.collider.global_position,start,end)
			detonate(target)
			return
	global_position = end
	if wall:
		bounces += 1
		if bounces >= 5:
			detonate()
			return
		heading = heading.bounce(wall.normal).slide(Vector3.UP).normalized()
		if heading.is_zero_approx(): heading = Vector3.FORWARD
		speed *= 1.18
		global_position += wall.normal*.05
		if bounces == 2:
			visual.queue_free()
			visual = preload("res://scripts/EffectVisuals.gd").build(&"corrupt_fire")
			add_child(visual)
			set_meta("effect","corrupt_fire")
