extends "res://tests/killer.gd"

const House := preload("res://maps/NewGlassHouses.gd")
const Starts := preload("res://maps/TeamSpawns.gd")

func run():
	var arena := House.new()
	root.add_child(arena)
	var routes := preload("res://maps/ArenaRoutes.gd").new(arena)
	await wait_for_routes(routes)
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
	arena.free()
	await physics_frame
	for layout in preload("res://maps/Arenas.gd").MAPS:
		await check_generator_sites(layout)
	quit(failures)

func check_generator_sites(layout):
	const Objectives := preload("res://gameplay/RelayObjectives.gd")
	var arena: Node3D = layout.new()
	root.add_child(arena)
	# Check every possible placement, with colliders in place.
	for site in Objectives.POINTS:
		var station := Objectives.Station.new()
		station.position = site
		arena.add_child(station)
	arena.set_meta("generator_sites",Objectives.POINTS)
	var routes := preload("res://maps/ArenaRoutes.gd").new(arena)
	await wait_for_routes(routes)
	for site in Objectives.POINTS+Objectives.GEAR_SITES:
		var goal: Vector3 = site+Vector3.BACK*1.46 if site in Objectives.POINTS else site
		var path := routes.route(House.SURVIVOR_SPAWN,goal)
		check(not path.is_empty() and path[-1].distance_to(goal)<.65,"%s generator or gear at %s" % [layout.TITLE,site])
	arena.free()
	await physics_frame

func wait_for_routes(routes):
	# Navigation bakes asynchronously even when test frames run without throttling.
	var deadline := Time.get_ticks_msec()+5000
	while Time.get_ticks_msec() < deadline:
		await physics_frame
		if not routes.route(House.HUNTER_SPAWN,House.SURVIVOR_SPAWN).is_empty(): return
		OS.delay_msec(5)
