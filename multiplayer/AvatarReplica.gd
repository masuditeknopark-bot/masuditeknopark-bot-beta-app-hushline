extends Node3D

const View := preload("res://systems/FighterView.gd")
const OUTLINE := preload("res://assets/reveal.gdshader")
# A short history absorbs variations in packet spacing. Each frame samples
# the server timeline, so a faster display doesn't change movement speed.
const BUFFER_TICKS := 4.5
const SNAP_DISTANCE := 5.5
var profile: Resource
var model
var samples: Array = []
var render_tick := 0.0
var highlighted := false
var translucent := false
var golem := false
var skin_index := 0
var meshes: Array[Node]
var outline := ShaderMaterial.new()
var bars

func _ready():
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	model = load(profile.get_meta("model")).new()
	add_child(model)
	model.dress(profile)
	bars = preload("res://UI/FighterBars.gd").new()
	add_child(bars)
	bars.position.y = float(profile.get_meta("visual_height",1.9)) + .45
	meshes = model.find_children("*","MeshInstance3D",true,false)
	outline.shader = OUTLINE

func apply_pose(pose: Array, tick: int):
	if not samples.is_empty():
		if tick <= samples[-1][0]:
			return
		if samples[-1][1].distance_to(pose[2]) > SNAP_DISTANCE or tick - samples[-1][0] > 15:
			samples.clear()
	if pose.size() > 15:
		bars.set_values(pose[12],pose[13],pose[14],pose[15])
		bars.visible = not pose[8]
	if model.has_method("show_body") and pose.size()>20:
		model.show_body(pose[18],pose[19])
		bars.position.y = 2.35 if pose[18]>=0 else float(profile.get_meta("visual_height"))+.45
		if pose[20]>model.bursts and not samples.is_empty():
			model.burst()
		model.bursts = pose[20]
	if profile.resource_name=="Rochas313" and pose.size()>17:
		model.scale.x = pose[17]
		model.scale.z = pose[17]
	if samples.is_empty():
		position = pose[2]
		model.rotation.y = pose[3]
		model.scale.y = pose[5]
		render_tick = tick-BUFFER_TICKS
	samples.append([tick,pose[2],pose[3],pose[4],pose[5],pose[6],pose.size()>10 and pose[10],pose.size()>16 and pose[16]])
	if pose.size()>9 and golem != pose[9] and model.has_method("set_golem"):
		golem = pose[9]
		model.set_golem(golem)
	if pose.size()>11 and skin_index != pose[11]:
		skin_index = pose[11]
		model.apply_skin(skin_index)
		meshes = model.find_children("*","MeshInstance3D",true,false)
	if highlighted != pose[7]:
		highlighted = pose[7]
		for piece in meshes:
			piece.material_overlay = outline if highlighted else null
	if translucent != pose[8]:
		translucent = pose[8]
		View.ghost(meshes,translucent,profile.resource_name == "Noob" and skin_index == 0)

# Called immediately before camera follow in NetworkMatch._process.
func advance(delta: float):
	if samples.is_empty():
		return
	var latest: float = samples[-1][0]
	render_tick = clampf(render_tick+delta*Engine.physics_ticks_per_second,latest-9.0,latest)
	while samples.size()>1 and samples[1][0] <= render_tick:
		samples.pop_front()
	var a: Array = samples[0]
	var b: Array = samples[1] if samples.size()>1 else a
	var fraction := clampf((render_tick-a[0])/maxf(1,b[0]-a[0]),0,1)
	position = a[1].lerp(b[1],fraction)
	model.rotation.y = lerp_angle(a[2],b[2],fraction)
	model.scale.y = lerpf(a[4],b[4],fraction)
	if model.get("reaching") != null:
		model.reaching = a[7]
	model.animate(lerpf(a[3],b[3],fraction),delta)
	model.animate_stun(a[6],delta)
	if model.has_method("pose_attack"):
		var same_action := floori(a[5]*.5) == floori(b[5]*.5)
		model.pose_attack(lerpf(a[5],b[5],fraction) if same_action else a[5])
