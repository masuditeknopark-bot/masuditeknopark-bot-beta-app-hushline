extends "res://characters/LinkedSkin.gd"

var action := 1.0

func _process(delta):
	if not is_visible_in_tree(): return
	var actor = get_parent()
	var run: float = actor.sprint
	var stride: float = sin(actor.gait)*actor.moving
	var lift: float = cos(actor.gait-.12)*actor.moving
	var idle: float = sin(actor.breath)*(1.0-actor.moving)
	var chest := Vector3(.055+.28*run+.025*idle,.13*stride+.055*idle,.045*lift)
	var swing := sin(actor.gait-.18)*float(actor.moving)*lerpf(.34,.78,run)
	var spread := .08+.035*run+.018*idle
	# Joint 2 is Hacklord’s right arm (screen left in the front view).
	var carry := Vector3(-2.99-.24*run+.14*swing-.035*idle,-.04,-spread)
	var slot := floori(action*.5)-1
	var t := fposmod(action,2.0)
	var combat := 0.0
	if slot >= 0:
		combat = smoothstep(0,.29,t)*(1.0-smoothstep(.77,1,t))
	var rest := (1.0-float(actor.moving))*(1.0-combat)
	var shift := cos(actor.breath)*rest
	chest += Vector3(.075*rest,-.23*rest-.035*shift,-.035*rest+.018*shift)
	carry += Vector3(-.125+.024*shift,.04,.135+.016*idle)*rest
	var arm := Basis.from_euler(chest)*Basis.from_euler(carry)
	var left := Vector3(.13-.42*stride,.08,.13+.05*idle)
	var right := Vector3(-.16+.42*stride,-.12,-.14-.05*idle)
	var load_up := smoothstep(0,.48,t)*(1.0-smoothstep(.48,.68,t))
	var hit := smoothstep(.48,.68,t)*(1.0-smoothstep(.7,1,t))
	var pulse := sin(PI*t)
	var eye := 1.0
	match slot:
		0: # Slash
			chest.y += -.93*load_up+.98*hit
			left += Vector3(-2.46,.35,1.02)*load_up+Vector3(-1.38,-1.04,-.45)*hit
			right.x += .65*hit
		1: # Mass Infection
			chest += Vector3(-.24,-.7,.14)*load_up+Vector3(.42,.86,-.12)*hit
			left += Vector3(-2.82,.34,.44)*load_up+Vector3(-1.05,-.69,.38)*hit
			right += Vector3(-2.52,-.28,-.54)*load_up+Vector3(-1.11,.65,-.42)*hit
		2: # Entanglement
			chest.y += -.84*load_up+.72*hit
			right += Vector3(.81,-.4,-.83)*load_up+Vector3(-1.66,.24,.04)*hit
			left += Vector3(-.96,-.3,.57)*load_up
		4: # Raise a minion
			chest.x += .48*load_up-.23*hit
			left += Vector3(-1.93,0,.78)*pulse
			right += Vector3(-2.23,0,-.8)*hit
			eye += 1.4*pulse
		5: # Unstable Eye
			left += Vector3(-2.24,-.4,-.55)*pulse
			chest.z -= .18*pulse
			eye += 2.15*pulse
		6: # Close-range finishing stroke
			chest += Vector3(-.19,-.89,.22)*load_up+Vector3(.59,.83,0)*hit
			left += Vector3(-2.94,0,.42)*load_up+Vector3(-.9,-.35,.1)*hit
			right += Vector3(-1.78,0,-.41)*pulse
			eye += hit
	# Keep the weapon arm steadier than the free arm during locomotion.
	left = carry.lerp(left,combat)
	right = Vector3(-.12-.24*run-swing-.048*idle-.13*rest+.028*shift,-.09,spread+.025*rest).lerp(right,combat)
	if actor.wave_left > 0:
		left = actor.limbs[3].rotation * Vector3(-1,-1,1)
	# Counter the shoulder swing so the carried blade trails above the right hand.
	var trail := Basis(Vector3.UP,-PI+.24+.018*stride+.025*rest)*Basis(Vector3.RIGHT,-.06-.018*idle-.028*lift+.164*rest)*Basis(Vector3.BACK,-.23+1.74*rest)
	var strike := Basis(Vector3.RIGHT,.65)*Basis(Vector3.UP,-.46)
	var blade := sword_grips[0]
	blade.basis = (arm.inverse()*trail*strike.inverse()).slerp(Basis.IDENTITY,combat)
	blade.position.z = lerpf(.045,.28,combat)
	sword_grips[1].visible = combat > .001
	sword_grips[1].scale = Vector3.ONE*maxf(.001,combat)
	# Pivot the upper body at the waist and keep the foot cycle independent.
	var waist := Vector3.UP*.64
	var sway := Vector3(.036*lift,.025*idle-.052*stride*stride,0)
	sway.x += .018*shift
	basis = Basis.from_euler(chest)
	position = waist+sway-basis*waist
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var hip := waist+Vector3(.16*side,.1*maxf(0,side*lift),0)
		# Keep both feet planted while the upper body breathes.
		hip += Vector3(.075*side,0,.065*side)*rest
		joints[i].position = basis.inverse()*(hip+sway*(1.0-rest)-position)
		joints[i].basis = basis.inverse()*Basis(Vector3.UP,side*.22*rest)*Basis(Vector3.RIGHT,side*stride*lerpf(.45,.84,run))
	# Lower the pivot to the elbow so the upright fist stays at shoulder height.
	var shoulder := Vector3(-.48,1.216,0)
	var elbow := Vector3(-.5,.8+.018*idle-.012*rest,.16+.04*rest)
	var tucked := 0.0 if actor.wave_left > 0 else 1.0-combat
	joints[2].position = shoulder.lerp(elbow,tucked)
	joints[2].rotation = left
	joints[3].rotation = right
	$EyeFlare.scale = Vector3(eye,sqrt(eye),1)
	elapsed += delta*(1.0+.45*run+1.2*hit)
	move_links()

# Share the seamless smoke texture and billboard mesh across Hacklord instances.
static var mist: MultiMesh
static var blade_mist: MultiMesh

func shade_armor():
	for part in find_children("*", "MeshInstance3D", true, false):
		var base := part.mesh.surface_get_material(0) as StandardMaterial3D
		if not base or base.albedo_color.a == 0.0: continue
		var key: String = part.name.get_slice("_", 0)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://characters/HacklordArmor.gdshader")
		mat.set_shader_parameter("fabric", base.albedo_texture)
		mat.set_shader_parameter("tint", base.albedo_color)
		match key:
			"Handle1":
				mat.set_shader_parameter("hair", 1.0)
			"Meshpart8", "Meshpart11":
				# Measure from the cuff center along the unposed arm.
				var up: Vector3 = part.transform.basis.transposed() * Vector3.UP
				mat.set_shader_parameter("cuff", Vector4(up.x, up.y, up.z, -up.dot(part.get_aabb().get_center())))
			"Meshpart1":
				mat.set_shader_parameter("highlight", 1.3)
			"Crown1":
				mat.set_shader_parameter("crest", true)
			"Meshessword031":
				mat.set_shader_parameter("highlight", 0.24)
			"Hacklord1x1x1x15":
				mat.set_shader_parameter("mask", true)
			"Belt1", "Belt2", "Belt3", "Meshpart5", "Meshpart4", "Meshpart2":
				mat.set_shader_parameter("tint", Color.BLACK)
		if key in ["Coffin1", "Rpants1", "Lpants1", "Meshpart6", "Meshpart9", "Meshpart8", "Meshpart11"]:
			var outline := ShaderMaterial.new()
			outline.shader = preload("res://characters/HacklordOutline.gdshader")
			outline.set_shader_parameter("center", part.get_aabb().get_center())
			mat.next_pass = outline
		part.material_override = mat

func make_chains():
	shade_armor()
	super.make_chains()
	if not mist:
		var noise := FastNoiseLite.new()
		noise.frequency = .048
		noise.fractal_octaves = 4
		var clouds := NoiseTexture2D.new()
		clouds.width = 128
		clouds.height = 128
		clouds.seamless = true
		clouds.noise = noise
		var material := ShaderMaterial.new()
		material.shader = preload("res://characters/HacklordMist.gdshader")
		material.set_shader_parameter("clouds",clouds)
		var quad := QuadMesh.new()
		quad.material = material
		mist = MultiMesh.new()
		mist.transform_format = MultiMesh.TRANSFORM_3D
		mist.use_custom_data = true
		mist.mesh = quad
		mist.instance_count = 58
		mist.custom_aabb = AABB(Vector3(-1.5,-.4,-1.2),Vector3(3,3.2,2.4))
		for i in mist.instance_count:
			var angle := i*2.4
			var spark := i >= 22
			var radius := .84 if spark else .59
			var pos := Vector3(radius*sin(angle),.26+fmod(i*.371,1.23),.27*cos(angle)-.23)
			mist.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
			mist.set_instance_custom_data(i,Color(fmod(i*.618,1.0),fmod(i*.413,1.0),float(spark),1))
		# The blade extends from the grip along this axis in the imported sword mesh.
		blade_mist = MultiMesh.new()
		blade_mist.transform_format = MultiMesh.TRANSFORM_3D
		blade_mist.use_custom_data = true
		blade_mist.mesh = quad
		blade_mist.instance_count = 28
		for i in blade_mist.instance_count:
			var pos := Vector3(-.421,-.572,.704) * (.25 + 1.36 * fmod(i*.618, 1.0))
			blade_mist.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))
			blade_mist.set_instance_custom_data(i, Color(fmod(i*.381,1.0), fmod(i*.423,1.0), 2.0, 1))
	var trail := MultiMeshInstance3D.new()
	trail.multimesh = blade_mist
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sword_grips[0].add_child(trail)
	var aura := MultiMeshInstance3D.new()
	aura.multimesh = mist
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aura)
