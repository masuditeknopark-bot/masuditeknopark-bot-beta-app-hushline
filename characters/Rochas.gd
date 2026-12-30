extends "res://characters/Traveler.gd"

const Visual := preload("res://scripts/RochasVisual.gd")
var shell: Node3D
var stride := 0.0
var moving := 0.0
var chest: Node3D
var head: Node3D
var rest_pose: Array[Vector3] = []
static var sections := {}

func joint(parent: Node3D, offset: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = offset
	return pivot

# Index boundaries in the imported parasite GLB. Keep whole disconnected
# components together, including the claws and the cap.
func attach(piece: MeshInstance3D, pivot: Node3D, start: int, end: int):
	var key := Vector3i(str(piece.name).to_int(),start,end)
	if not sections.has(key):
		var arrays := piece.mesh.surface_get_arrays(0)
		arrays[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX].slice(start,end)
		var section := ArrayMesh.new()
		section.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		section.surface_set_material(0,piece.get_active_material(0))
		sections[key] = section
	var part := MeshInstance3D.new()
	part.mesh = sections[key]
	pivot.add_child(part)
	var local := piece.transform
	var ancestor := piece.get_parent()
	while ancestor != shell:
		local = ancestor.transform * local
		ancestor = ancestor.get_parent()
	local.origin -= pivot.position
	if pivot.get_parent() == chest:
		local.origin -= chest.position
	part.transform = local

func dress(profile: Resource):
	shell = Visual.fit_model(preload("res://assets/rochas313_parasite.glb"),Vector3(0,2.15,0))
	add_child(shell)
	shell.scale = Vector3.ONE * (float(profile.get_meta("visual_height",2.15)) / 2.15 if profile else 1.0)
	chest = joint(shell,Vector3(.12,.77,-.06))
	head = joint(chest,Vector3(0,.75,0))
	limbs = [joint(shell,Vector3(-.075,.76,-.06)),joint(chest,Vector3(-.52,.65,0)),
		joint(shell,Vector3(.31,.76,-.06)),joint(chest,Vector3(.58,.65,0))]
	var mount := shell.get_child(0)
	for piece in mount.find_children("*","MeshInstance3D",true,false):
		match str(piece.name):
			"Object_2","Object_3","Object_4":
				attach(piece,head,0,piece.mesh.surface_get_array_index_len(0))
			"Object_5":
				attach(piece,limbs[3],0,piece.mesh.surface_get_array_index_len(0))
			"Object_6":
				attach(piece,limbs[1],0,27294)
			"Object_7":
				attach(piece,head,0,15855)
				attach(piece,limbs[3],15855,16719)
				attach(piece,limbs[1],16719,27471)
			"Object_8":
				attach(piece,limbs[1],0,5376)
				attach(piece,limbs[3],5376,6750)
				attach(piece,limbs[1],6750,11541)
			"Object_9":
				attach(piece,limbs[3],0,132)
				attach(piece,limbs[0],132,264)
				attach(piece,limbs[2],264,396)
				attach(piece,chest,396,528)
	mount.free()
	if DisplayServer.get_name() != "headless":
		light_model()

func light_model():
	for piece in shell.find_children("*","MeshInstance3D",true,false):
		for surface in piece.mesh.get_surface_count():
			var source := piece.get_active_material(surface) as StandardMaterial3D
			if source:
				var material := source.duplicate() as StandardMaterial3D
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
				material.emission_enabled = true
				material.emission = material.albedo_color
				material.emission_texture = material.albedo_texture
				material.emission_energy_multiplier = .18
				piece.set_surface_override_material(surface,material)

func animate(speed: float, delta: float):
	phase = fposmod(phase+delta*2.6,TAU)
	moving = lerpf(moving,clampf(speed/7.5,0,1),1.0-exp(-12.0*delta))
	stride = fposmod(stride+delta*(5.0+moving*9.5),TAU)
	var breath := sin(phase)
	var swing := sin(stride)*moving
	var lift := cos(stride)*moving
	shell.position = Vector3(.032*lift,-.055*swing*swing,0)
	chest.position.y = .77+.014*breath
	chest.rotation = Vector3(.24*moving+.035*breath,.23*swing,.072*lift)
	head.rotation = Vector3(-.16*moving-.05*sin(phase-.4),.12*sin(phase)-.12*swing,.055*breath)
	for side in [0,2]:
		var sign_side := 1.0 if side==0 else -1.0
		limbs[side].rotation.x = sign_side*.71*swing
		limbs[side].position.y = .76+.105*maxf(0.0,-sign_side*lift)
	var heavy_arm := sin(stride-.58)*moving
	limbs[1].rotation = Vector3(-.32-.34*heavy_arm+.07*sin(phase-.65),-.1-.16*swing,-.16-.07*breath-.09*moving)
	limbs[3].rotation = Vector3(-.18+.68*swing-.06*breath,.05,.11+.04*sin(phase+.5))
	rest_pose = [chest.rotation,limbs[1].rotation,limbs[3].rotation]

func pose_attack(progress: float):
	if rest_pose.is_empty():
		return
	# M1 lands at 0.375 of the shared swing timeline.
	var draw := smoothstep(0.0,.28,progress)
	var strike := smoothstep(.28,.375,progress)
	var recover := 1.0-smoothstep(.42,1.0,progress)
	var wind := draw*(1.0-strike)
	chest.rotation = rest_pose[0]+Vector3(-.18*wind+.34*strike,-.56*wind+.6*strike,.16*wind)*recover
	limbs[1].rotation = rest_pose[1]+Vector3(.8*wind-1.36*strike,.36*strike,-.93*wind)*recover
	limbs[3].rotation = rest_pose[2]+Vector3(-.54*wind+.67*strike,0,.32*draw)*recover

var outfits := {}

func apply_skin(index: int):
	shell.visible = index < 3
	if index in [3,4,5,6] and not outfits.has(index):
		var outfit := preload("res://characters/LinkedSkin.gd").new()
		add_child(outfit)
		outfit.build(false,index == 4,{5:"toon_john_doe",6:"obby_john_doe"}.get(index,""))
		outfits[index] = outfit
	for id in outfits:
		outfits[id].visible = id == index
	super.apply_skin(0 if index >= 3 else index)
