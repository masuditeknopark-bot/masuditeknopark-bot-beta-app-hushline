extends "res://scripts/Set.gd"

const CENTER := Vector3(-20,0,-12)

const FUSE := 15.0
var arena
var participants := []
var holder
var previous
var fuse := FUSE
var lock := 0.0
var token := Node3D.new()
var label := Label3D.new()

func setup():
	arena = get_parent()
	for i in 4:
		var angle := i*PI/2
		var edge := CENTER+Vector3(0,0,9.2).rotated(Vector3.UP,angle)
		block(edge+Vector3.UP*.65,Vector3(18.6,1.3,.2),"433431").rotation.y = angle
		block(edge+Vector3.UP*1.32,Vector3(18.6,.06,.23),"ff992e",false,true).rotation.y = angle
	participants.append(arena.player)
	arena.player.skills_disabled = true
	arena.hud.survivor_labels = PackedStringArray()
	arena.player.position = CENTER+Vector3(0,.05,7)
	for i in range(1,8):
		var point := CENTER+Vector3(0,.05,7).rotated(Vector3.UP,i*TAU/8)
		var bot = arena.spawn_survivor(point,arena.routes,null,false)
		bot.ai_enabled = false
		participants.append(bot)
	add_child(token)
	var potato := MeshInstance3D.new()
	potato.mesh = SphereMesh.new()
	potato.scale = Vector3(.64,.41,.42)
	potato.rotation.z = .4
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("ec952e")
	skin.emission_enabled = true
	skin.emission = Color("ad4212")
	potato.material_override = skin
	token.add_child(potato)
	for i in 5:
		var eye := MeshInstance3D.new()
		eye.mesh = SphereMesh.new()
		eye.scale = Vector3.ONE*.065
		eye.position = Vector3((i-2)*.16,.26*(1 if i%2 else -1),.86 if i in [0,4] else .94)
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color("813d19")
		eye.material_override = dark
		potato.add_child(eye)
	token.add_child(label)
	label.position.y = .44
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("ffbe51")
	label.font_size = 56
	label.no_depth_test = true
	holder = arena.player
	step(0)

func step(delta: float):
	fuse -= delta
	lock -= delta
	if fuse <= 0:
		var victim = holder
		participants.erase(victim)
		blast(victim.position+Vector3.UP)
		victim.health.kill()
		if arena.round_state.ended: return
		holder = participants.pick_random()
		previous = null
		fuse = FUSE
		lock = .8
	var nearest
	var distance := INF
	for actor in participants:
		if actor == holder or (actor == previous and lock > -.8 and participants.size()>2): continue
		var d: float = actor.position.distance_to(holder.position)
		if d < distance:
			nearest = actor
			distance = d
	if nearest and distance < 2.25 and lock <= 0:
		previous = holder
		holder = nearest
		nearest = previous
		lock = 1.1
	for bot in participants:
		if bot == arena.player: continue
		var direction: Vector3 = bot.position-holder.position
		if bot == holder:
			direction = nearest.position-bot.position
			if lock > 0: direction = -direction
		else:
			direction = direction.normalized()-.135*(bot.position-CENTER)+.47*Vector3.UP.cross(direction.normalized())
		direction.y = 0
		direction = direction.normalized().rotated(Vector3.UP,-bot.pivot.rotation.y)
		bot.controls.stick = Vector2(direction.x,direction.z)
		bot.controls.fast = bot == holder
	token.position = holder.position+Vector3.UP*(2.64+.08*sin(fuse*5))
	token.rotation.y = sin(fuse*3)*.7
	label.text = "%ds" % ceili(fuse)
	var mine: bool = holder == arena.player
	label.visible = not mine
	arena.survival_hud.banner.text = "HOT POTATO   •   %.1fs" % fuse
	arena.survival_hud.banner.modulate = Color("ff7254" if mine else "ffce77")
	arena.survival_hud.objective.text = ("Dekati survivor untuk mengoper" if mine else "Jauhi pemegang kentang")+"   •   %d tersisa" % participants.size()

func blast(point: Vector3):
	var burst := MeshInstance3D.new()
	burst.mesh = SphereMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color("ffae42")
	burst.material_override = mat
	add_child(burst)
	burst.position = point
	var tween := burst.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(burst,"scale",Vector3.ONE*4,.38)
	tween.parallel().tween_property(mat,"albedo_color:a",0.0,.4)
	tween.tween_callback(burst.queue_free)
