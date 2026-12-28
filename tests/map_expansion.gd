extends "res://tests/killer.gd"

const House := preload("res://maps/GlassHouse.gd")
const Starts := preload("res://maps/TeamSpawns.gd")

func run():
	var arena := House.new()
	root.add_child(arena)
	var routes := preload("res://maps/ArenaRoutes.gd").new(arena)
	for i in 240:
		await physics_frame
		if not routes.route(House.HUNTER_SPAWN,House.SURVIVOR_SPAWN).is_empty(): break
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = BoxShape3D.new()
	query.shape.size = Vector3(1.8,3,1.8)
	var world := arena.get_world_3d().direct_space_state
	for spawn in Starts.lane(-1)+Starts.lane(1)+[House.SURVIVOR_SPAWN]:
		query.transform = Transform3D(Basis.IDENTITY,spawn+Vector3.UP*1.5)
		check(world.intersect_shape(query,1).is_empty(),"clear spawn %s" % spawn)
		check(not world.intersect_ray(PhysicsRayQueryParameters3D.create(spawn+Vector3.UP*.1,spawn-Vector3.UP*.2)).is_empty(),"floor %s" % spawn)
		var path := routes.route(Vector3.ZERO,spawn)
		check(not path.is_empty() and path[-1].distance_to(spawn)<1,"reachable spawn %s" % spawn)
	for point in preload("res://gameplay/RelayObjectives.gd").POINTS:
		var path := routes.route(Vector3.ZERO,point)
		check(not path.is_empty() and path[-1].distance_to(point)<1.65,"relay %s" % point)
	quit(failures)
