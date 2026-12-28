extends "res://characters/Traveler.gd"

const BASE_HEIGHT := 2.05
var rig_scale := 1.0
var blast_radius := 18.0
static var marked_mesh: ArrayMesh

# Bind the pattern to rest coordinates so spots follow the skinned limbs.
static func skin_mesh(source: Mesh) -> ArrayMesh:
	if marked_mesh == null:
		marked_mesh = ArrayMesh.new()
		var arrays := source.surface_get_arrays(0)
		var uv := PackedVector2Array()
		for v in arrays[Mesh.ARRAY_VERTEX]:
			uv.append(Vector2(v.x+v.z*.33,v.y))
		arrays[Mesh.ARRAY_TEX_UV2] = uv
		marked_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return marked_mesh

var shell: Node3D
var bones: Skeleton3D
var copied
var current := -1
var morph := 0.0
var clock := 0.0
var crawl := 0.0
var attack := 0.0
var bursts := 0

func dress(profile: Resource):
	rig_scale = .166 * float(profile.get_meta("visual_height")) / BASE_HEIGHT
	blast_radius = profile.get_meta("explode_radius")
	shell = preload("res://assets/flower.glb").instantiate()
	add_child(shell)
	shell.scale = Vector3.ONE*rig_scale
	bones = shell.find_children("*","Skeleton3D",true,false)[0]
	var dark := ShaderMaterial.new()
	dark.shader = preload("res://assets/flower_marks.gdshader")
	var edge := ShaderMaterial.new()
	edge.shader = preload("res://assets/flower_edge.gdshader")
	dark.next_pass = edge
	for mesh in shell.find_children("*","MeshInstance3D",true,false):
		mesh.mesh = skin_mesh(mesh.mesh)
		mesh.material_override = dark
	for tag in ["thigh.L_029","upper_arm.L_07","thigh.R_034","upper_arm.R_017"]:
		var joint := BoneAttachment3D.new()
		bones.add_child(joint)
		joint.bone_name = tag
		limbs.append(joint)
	animate(0,0)

func show_body(index: int, remaining: float):
	morph = remaining
	if index==current:
		return
	current = index
	if is_instance_valid(copied):
		copied.queue_free()
		copied = null
	shell.visible = index<0
	if index>=0:
		var profile = preload("res://characters/Roster.gd").PROFILES[index]
		copied = load(profile.get_meta("model")).new()
		add_child(copied)
		copied.dress(profile)
		var nameplate := Label3D.new()
		nameplate.text = profile.resource_name
		nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		nameplate.position.y = 2.12
		nameplate.pixel_size = .005
		copied.add_child(nameplate)

func turn(tag: String, axis: Vector3, angle: float):
	var i := bones.find_bone(tag)
	var parent := bones.get_bone_parent(i)
	var space := bones.get_bone_global_rest(parent).basis
	var rest := bones.get_bone_rest(i).basis.get_rotation_quaternion()
	bones.set_bone_pose_rotation(i,Quaternion((space.inverse()*axis).normalized(),angle)*rest)

func animate(speed: float, delta: float):
	clock += delta
	if current>=0:
		copied.animate(speed,delta)
		copied.position.x = .085*sin(clock*135) if fmod(clock,2.7)<.11 else 0.0
		return
	crawl = lerpf(crawl,smoothstep(4,11,speed),1-exp(-10*delta))
	pace = lerpf(pace,minf(speed,11.0),1.0-exp(-12.0*delta))
	phase = fposmod(phase+delta*(4+pace),TAU)
	gait_mix = minf(1,pace/4)
	var step := sin(phase)*gait_mix
	var twitch := pow(maxf(0,cos(clock*2.7)),22)*sin(clock*41)
	shell.position.y = -.14*crawl+.025*sin(clock*3)+.07*step*step
	shell.scale.y = rig_scale*(1-.65*morph+.08*morph*sin(clock*42))
	turn("spine.001_02",Vector3.RIGHT,.32+1.03*crawl+.04*sin(clock*3))
	turn("spine.006_05",Vector3.RIGHT,-.18-.86*crawl)
	turn("spine.003_04",Vector3.UP,.1+.19*twitch+.14*step)
	for side in [-1,1]:
		var left: bool = side==1
		var swing: float = step*side
		turn("thigh.L_029" if left else "thigh.R_034",Vector3.RIGHT,-.66*crawl-.55*swing)
		turn("shin.L_030" if left else "shin.R_035",Vector3.RIGHT,.92*crawl+.42*maxf(0,swing))
		arm_pose(left,swing)
		turn("forearm.L_08" if left else "forearm.R_018",Vector3.RIGHT,-.72*crawl+.24*swing)

func arm_pose(left: bool, swing: float):
	var i := bones.find_bone("upper_arm.L_07" if left else "upper_arm.R_017")
	var space := bones.get_bone_global_rest(bones.get_bone_parent(i)).basis
	var down := Quaternion(Vector3.UP,1.44 if left else -1.44)
	var pitch := -.24-1.36*crawl+.36*swing
	if not left:
		pitch -= attack*1.6
	var rotation := Quaternion(Vector3.RIGHT,pitch)*down
	var rest := bones.get_bone_rest(i).basis
	bones.set_bone_pose_rotation(i,(space.inverse()*Basis(rotation)*space*rest).get_rotation_quaternion())

func animate_idle_preview(delta: float):
	wave_time = maxf(0,wave_time-delta)
	attack = sin(PI*wave_time/1.2)
	animate(0,delta)

func pose_attack(progress: float):
	attack = strike_weight(progress)
	arm_pose(false,-sin(phase)*gait_mix)

func burst():
	bursts += 1
	var ring := MeshInstance3D.new()
	ring.mesh = TorusMesh.new()
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("ff2040")
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = red
	get_parent().get_parent().add_child(ring)
	ring.global_position = global_position+Vector3.UP*.25
	var tween := ring.create_tween()
	tween.tween_property(ring,"scale",Vector3(blast_radius,.6,blast_radius),.3)
	tween.tween_callback(ring.queue_free)
