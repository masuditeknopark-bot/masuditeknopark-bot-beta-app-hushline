extends RefCounted

const Pieces := preload("res://scripts/Set.gd")

static func build(effect: StringName) -> Node3D:
	if effect in [&"zombie",&"hack_zombie"]:
		var zombie := preload("res://characters/Zombie.gd").new()
		zombie.hacklord = effect == &"hack_zombie"
		return zombie
	if effect == &"hack_wave":
		return preload("res://scripts/HackWave.gd").new()
	if effect == &"hack_tether":
		return preload("res://scripts/HackTether.gd").new()
	if effect == &"courier":
		return preload("res://characters/PizzaCourier.gd").new()
	if effect in [&"azure_body",&"azure_statue"]:
		var azure := preload("res://characters/Azure.gd").new()
		azure.dress(null)
		azure.set_golem(effect == &"azure_statue")
		return azure
	var model := Pieces.new()
	match effect:
		&"corrupt", &"corrupt_fire":
			var lit := effect == &"corrupt_fire"
			model.block(Vector3.ZERO,Vector3(.58,.32,.32),"ff7900" if lit else "96142a",false,true)
			for side in [-1,1]:
				model.block(Vector3(side*.16,.18,0),Vector3(.13,.08,.13),"fff892" if lit else "ff5362",false,true)
		&"wave":
			for i in range(-3,4):
				var x: float = i*.48
				model.block(Vector3(x,.75+absf(x)*.25,absf(x)*.23),Vector3(.38,1.2-absf(x)*.5,.13),"8cf2ae",false,true)
				model.block(Vector3(x,.38,absf(x)*.23+.1),Vector3(.27,.15,.14),"136841",false,true)
		&"portal":
			var ring := MeshInstance3D.new()
			var mesh := TorusMesh.new()
			mesh.inner_radius = .83
			mesh.outer_radius = .96
			mesh.rings = 20
			mesh.ring_segments = 8
			ring.mesh = mesh
			ring.position.y = 1.03
			ring.rotation.x = PI*.5
			var material := StandardMaterial3D.new()
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.albedo_color = Color("9affb5")
			ring.material_override = material
			model.add_child(ring)
			for i in range(-2,3):
				model.block(Vector3(i*.28,1.04,.05),Vector3(.09,1.25-abs(i)*.19,.045),"3b9671",false,true)
		&"tether":
			model.block(Vector3.ZERO,Vector3(.082,.082,1.0),"a4ffbb",false,true)
		&"azure_bulb":
			model.block(Vector3(0,.33,0),Vector3(.42,.65,.42),"673981",false)
			model.block(Vector3(0,.64,0),Vector3(.57,.38,.57),"c561ed",false,true)
		&"azure_vine":
			for i in range(-2,3):
				model.block(Vector3(i*.21,.25,0),Vector3(.09,.56,.12),"a44bcd",false,true).rotation.z = -.3*i
		&"azure_cone":
			for side in [-1,1]:
				model.block(Vector3(side*.72,.06,1.65),Vector3(.055,.06,3.6),"a64bf2",false,true).rotation.y = side*.4
		&"azure_bloom":
			for i in 20:
				var angle := TAU*i/20
				model.block(Vector3(sin(angle)*4.4,.12,cos(angle)*4.4),Vector3(.24,.19,.66),"c881ff",false,true).rotation.y = angle+PI*.5
		&"azure_tether":
			model.block(Vector3.ZERO,Vector3(.09,.09,1),"e48bff",false,true)
		&"azure_fissure":
			for i in 12:
				model.block(Vector3(sin(i*2.3)*.5,.04,i/12.0-.46),Vector3(.21,.075,.084),"b451fa",false,true)
	return model

static func azure_effect(source: Node3D, kind: StringName, at: Vector3, duration := 0.0) -> Node3D:
	var effect := build(kind)
	source.get_parent().add_child(effect)
	effect.global_position = at
	effect.add_to_group("network_effect")
	effect.set_meta("effect",kind)
	if duration > 0:
		var timer := Timer.new()
		timer.one_shot = true
		effect.add_child(timer)
		timer.timeout.connect(effect.queue_free)
		timer.start(duration)
	return effect

static func azure_trace(source: Node3D, start: Vector3, end: Vector3, kind: StringName, duration: float) -> Node3D:
	var effect := azure_effect(source,kind,(start+end)*.5,duration)
	var direction := end-start
	if direction.length_squared() > .001:
		effect.look_at(end,Vector3.UP if absf(direction.normalized().y)<.99 else Vector3.RIGHT,true)
		effect.scale.z = direction.length()
	return effect
