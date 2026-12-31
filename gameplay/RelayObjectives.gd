extends Node

const Station := preload("res://gameplay/GeneratorStation.gd")
const Puzzle := preload("res://UI/GeneratorPuzzle.gd")
const Prefs := preload("res://systems/GameSettings.gd")
const COUNT := 5
const POINTS := [Vector3(-40,0,-20),Vector3(10,0,0),Vector3(-10,0,30),Vector3(10,0,-40),
	Vector3(40,0,10),Vector3(-30,0,10),Vector3(0,0,-30),Vector3(20,0,40),Vector3(-50,0,30)]
const GEAR_SITES := [Vector3(-10,0,-40),Vector3(20,0,-20),Vector3(0,0,40),
	Vector3(30,0,10),Vector3(-20,0,20),Vector3(-40,0,0)]
var machines: Array[Station] = []
var pickups: Array[Node3D] = []
var gears := 0
var repaired := 0
var panel: Puzzle
var nearby: Station
var player
var clock
var hud
var hallucination := 0
var distortion := 0.0

func install(arena: Node3D, solo := false, noli := false, survivor := false):
	var sites := POINTS.duplicate()
	var kinds := [Puzzle.DOTS,Puzzle.BLOBS,Puzzle.GEARS,Puzzle.LOCKS,[Puzzle.DOTS,Puzzle.BLOBS,Puzzle.LOCKS].pick_random()]
	if solo:
		sites.shuffle()
		kinds.shuffle()
		if noli: kinds.append_array([Puzzle.DOTS,Puzzle.LOCKS])
	if survivor:
		for point in GEAR_SITES:
			spawn_gear(arena,point)
	for i in kinds.size():
		var machine := Station.new()
		machine.position = sites[i]
		machine.kind = kinds[i]
		machine.fake = i >= COUNT
		machines.append(machine)
		arena.add_child(machine)
	arena.set_meta("generator_sites",sites.slice(0,machines.size()))

func bind_player(actor, round_state, overlay):
	player = actor
	clock = round_state
	hud = overlay
	panel = Puzzle.new()
	hud.get_parent().add_child(panel)
	panel.solved.connect(solve_layer)
	player.health.damaged.connect(func(_amount): panel.cancel())
	player.health.depleted.connect(panel.cancel)
	clock.finished.connect(panel.cancel)

func spawn_gear(arena: Node3D, point: Vector3):
	var pickup := Node3D.new()
	pickup.position = point+Vector3.UP*.85
	arena.add_child(pickup)
	pickups.append(pickup)
	if DisplayServer.get_name() == "headless": return
	var icon := Sprite3D.new()
	icon.texture = preload("res://assets/generator_gear.svg")
	icon.pixel_size = .006
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pickup.add_child(icon)

func update_player(delta: float):
	if not is_instance_valid(clock) or clock.ended or not player.alive:
		return
	if distortion > 0:
		distortion = maxf(0,distortion-delta)
		var offset := hallucination*6*sin(floorf(distortion*3.)) if distortion > 0 else 0.
		hud.show_clock(maxi(0,ceili(clock.time_left+offset)))
		if distortion == 0: hallucination = 0
	for item in pickups:
		if item.visible and item.global_position.distance_to(player.global_position) < 1.65:
			item.hide()
			gears += 1
	var target: Station
	for machine in machines:
		if machine.progress < Station.LAYERS and machine.accessible(player.global_position):
			target = machine
			break
	if target != nearby or (target and player.controls.movement().length_squared() > .01):
		panel.cancel()
	if nearby != target:
		if nearby and nearby.sign_label: nearby.sign_label.show()
		if target and target.sign_label: target.sign_label.hide()
	nearby = target
	panel.offer(nearby,gears,delta)

func solve_layer():
	if not panel.active or not nearby or clock.ended or not player.alive:
		return
	if nearby.kind == Puzzle.GEARS:
		if gears == 0: return
		gears -= 1
		if nearby.progress == Station.LAYERS-1:
			gears = 0
			for pickup in pickups: pickup.hide()
	if nearby.fake:
		nearby.progress = (nearby.progress+1)%Station.LAYERS
		hallucination = 3 if nearby.progress == 0 else mini(3,hallucination+1)
		distortion = 8.
		player.reveal(distortion)
		player.condition.glitch.emit(1.0+hallucination,.18*hallucination)
		nearby.update_display()
	else:
		advance(nearby,player,clock)
	if clock.ended or nearby.progress in [0,Station.LAYERS] or (nearby.kind == Puzzle.GEARS and gears == 0):
		panel.cancel()
	else:
		panel.begin(nearby,gears)

func advance(machine: Station, worker, round_state):
	machine.progress += 1
	machine.update_display()
	if machine.progress == Station.LAYERS: repaired += 1
	worker.points_earned.emit(2)
	round_state.time_left = maxf(0.,round_state.time_left-2.4)
	if round_state.time_left <= .00001:
		round_state.finish()
	else:
		round_state.clock_changed.emit(ceili(round_state.time_left))

# Legacy network clients only send proximity, not puzzle inputs.
func step(delta: float, survivors: Array, round_state):
	if round_state == null or round_state.ended: return
	for machine in machines:
		if machine.progress == Station.LAYERS: continue
		for actor in survivors:
			if actor.alive and machine.accessible(actor.global_position):
				machine.held += delta
				if machine.held >= .8:
					advance(machine,actor,round_state)
					machine.held -= .8
					if round_state.ended: return
				break

func caption() -> String:
	var text := Prefs.phrase("Generators","Generator","発電機")+"  %d/%d" % [repaired,COUNT]
	if gears > 0:
		text += "   •   "+Prefs.phrase("Gears","Roda gigi","歯車")+"  %d" % gears
	return text
