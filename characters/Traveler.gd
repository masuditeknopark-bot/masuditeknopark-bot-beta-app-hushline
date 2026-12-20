extends "res://scripts/Set.gd"

var limbs := []
var phase := 0.0

func dress(profile: Resource):
	var coat: String = profile.get_meta("coat")
	block(Vector3(0,1.03,0),Vector3(.55,.64,.34),coat,false)
	block(Vector3(0,1.31,0),Vector3(.62,.15,.43),"e4b368",false)
	block(Vector3(0,1.57,0),Vector3(.45,.42,.42),"402f36",false)
	block(Vector3(0,1.54,.17),Vector3(.39,.28,.14),"cc8868",false)
	block(Vector3(0,1.77,0),Vector3(.5,.19,.48),"182834",false)
	block(Vector3(0,1.67,.1),Vector3(.53,.06,.51),"264652",false)
	block(Vector3(0,1.11,-.21),Vector3(.44,.52,.23),"253643",false)
	block(Vector3(0,1.16,-.33),Vector3(.31,.06,.02),"ffd894",false,true)
	for side in [-1,1]:
		block(Vector3(.1*side,1.56,.25),Vector3(.046,.064,.02),"191623",false)
		for arm in [false,true]:
			var joint := Node3D.new()
			joint.position = Vector3(side*(.36 if arm else .15),1.27 if arm else .76,0)
			add_child(joint)
			var part := block(Vector3(0,-.34,0),Vector3(.18 if arm else .22,.65,.23),coat if arm else "233647",false)
			part.reparent(joint,false)
			var tip := block(Vector3(0,-.67,.04),Vector3(.2 if arm else .24,.17,.3),"111a26",false)
			tip.reparent(joint,false)
			limbs.append(joint)

var torso_pivot: Node3D
var neck_pivot: Node3D
var gait_mix := 0.0
var pace := 0.0
var breathing := 0.0
var leg_height := 0.0
var wave_time := 0.0

# Assemble after clothing and equipment so every accessory follows its joint.
func rig_survivor():
	var parts := get_children()
	torso_pivot = Node3D.new()
	add_child(torso_pivot)
	torso_pivot.position.y = .76
	neck_pivot = Node3D.new()
	torso_pivot.add_child(neck_pivot)
	neck_pivot.position.y = .68
	for part in parts:
		if part == limbs[0] or part == limbs[2] or not part is Node3D:
			continue
		var on_head: bool = part is MeshInstance3D and part.position.y >= 1.49
		part.reparent(neck_pivot if on_head else torso_pivot,false)
		part.position.y -= 1.44 if on_head else .76

func animate(speed: float, delta: float):
	var weight := 1.0-exp(-13.0*delta)
	pace = lerpf(pace,minf(speed,8.0),weight)
	gait_mix = lerpf(gait_mix,clampf(speed/3.6,0,1),weight)
	var run := smoothstep(3.6,6.3,pace)
	phase = fposmod(phase+delta*(3.6+pace*1.43),TAU)
	breathing = fposmod(breathing+delta*(2.55+run),TAU)
	var breath := sin(breathing)
	var step := sin(phase)*gait_mix
	var lift := cos(phase)*gait_mix
	if torso_pivot:
		torso_pivot.position.y = .76+.013*breath-.035*step*step
		torso_pivot.rotation = Vector3(.025*breath+.18*run,.15*step,.045*lift)
		neck_pivot.rotation = Vector3(-.12*run-.028*breath,.10*sin(breathing)-.12*step,-.035*lift)
	if limbs.size()!=4:
		return
	if leg_height == 0.0:
		leg_height = limbs[0].position.y
	for i in [0,2]:
		var side := 1.0 if i==0 else -1.0
		limbs[i].rotation.x = side*step*lerpf(.42,.73,run)
		limbs[i].position.y = leg_height+maxf(0,side*lift)*lerpf(.055,.125,run)
		limbs[i+1].rotation = Vector3(-side*step*lerpf(.36,.76,run)-.07+.045*breath,0,-side*(.065+.025*breath+.09*run))

func animate_idle_preview(delta: float):
	animate(0,delta)
	if wave_time>0:
		wave_time = maxf(0,wave_time-delta)
		var amount := sin(PI*wave_time/1.2)
		limbs[3].rotation.x -= 2.35*amount
		limbs[3].rotation.z += .45*amount*sin(wave_time*20)

var stun_blend := 0.0
var stun_sway := 0.0

func animate_stun(stunned: bool, delta: float):
	stun_blend = move_toward(stun_blend,1.0 if stunned else 0.0,delta*7.0)
	stun_sway = fmod(stun_sway+delta*8.5,TAU) if stunned else 0.0
	rotation.x = .43*stun_blend
	rotation.z = (.13+sin(stun_sway)*.12)*stun_blend

var cosmetic_materials: Dictionary = {}

func apply_skin(index: int):
	const PALETTES := [Color.WHITE,Color("84e7ee"),Color("efa58c")]
	for mesh in find_children("*","MeshInstance3D",true,false):
		var original: Material = cosmetic_materials.get(mesh,mesh.material_override)
		var source := original as StandardMaterial3D
		if source == null and mesh.mesh and mesh.mesh.get_surface_count()>0:
			source = mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if not source:
			continue
		cosmetic_materials[mesh] = original
		if index == 0:
			mesh.material_override = original
		else:
			var tinted := source.duplicate() as StandardMaterial3D
			tinted.albedo_color *= PALETTES[index]
			mesh.material_override = tinted

func preview_wave():
	wave_time = 1.2
