extends "res://characters/Traveler.gd"

const MILESTONE := preload("res://assets/milestone_4_azure.glb")
var tentacles: Array[Node3D] = []
var tentacle_time := 0.0
var reach_blend := 0.0
var reaching := false
var imported_tentacles: Node3D
var textured_tentacles := false
var visual_rig := Node3D.new()
var model_limbs: Array[Node3D] = []
var gait_phase := 0.0
var gait_weight := 0.0
var run_blend := 0.0
var walk_speed := 2.775
var run_speed := 8.175

# Original low-poly character model, with animated limbs compatible with the roster.
func dress(profile: Resource):
	if profile:
		walk_speed = float(profile.get_meta("walk",walk_speed))
		run_speed = float(profile.get_meta("run",run_speed))
	var cloth := "171226"
	var shadow := "0b0914"
	var purple := "9d32d8"
	block(Vector3(0,1.08,0),Vector3(.66,.65,.4),cloth,false)
	block(Vector3(0,1.32,0),Vector3(.8,.16,.46),shadow,false)
	block(Vector3(0,1.61,0),Vector3(.43,.42,.4),shadow,false)
	for side in [-1,1]:
		block(Vector3(side*.11,1.67,.215),Vector3(.12,.055,.025),purple,false,true).rotation.z = side*.15
		block(Vector3(side*.09,1.51,.215),Vector3(.055,.09,.025),purple,false,true).rotation.z = side*.25
		for arm in [false,true]:
			var joint := Node3D.new()
			joint.position = Vector3(side*(.48 if arm else .17),1.35 if arm else .76,0)
			add_child(joint)
			limbs.append(joint)
			var part := block(Vector3(0,-.32,0),Vector3(.28 if arm else .3,.65,.32),cloth if arm else shadow,false)
			part.reparent(joint,false)
			var cuff := block(Vector3(0,-.61,.02),Vector3(.3,.16,.35),shadow,false)
			cuff.reparent(joint,false)
		var shard := block(Vector3(side*.19,1.10,-.3),Vector3(.07,.85,.09),shadow,false)
		shard.rotation.z = side*.35
		var sigil := block(Vector3(side*.11,1.09,.22),Vector3(.035,.32,.02),purple,false,true)
		sigil.rotation.z = side*.62
	block(Vector3(0,1.10,.225),Vector3(.27,.035,.02),purple,false,true)
	block(Vector3(0,1.85,0),Vector3(.96,.07,.7),shadow,false)
	for i in 4:
		var hat := block(Vector3(.055*i,1.92+.105*i,0),Vector3(.42-.08*i,.15,.36-.07*i),cloth,false)
		hat.rotation.z = -.12*i
	for part in get_children():
		if part is Node3D:
			part.hide()
	add_child(visual_rig)
	var mount := Node3D.new()
	visual_rig.add_child(mount)
	var imported := MILESTONE.instantiate() as Node3D
	mount.add_child(imported)
	imported_tentacles = imported.find_child("Tentacles1",true,false) as Node3D
	var bounds := mesh_bounds(imported,Transform3D.IDENTITY)
	if bounds.size.y > .001:
		var factor := 2.05 / bounds.size.y
		mount.basis = Basis(Vector3.UP,PI*.5).scaled(Vector3.ONE*factor)
		mount.position = -(mount.basis*Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z))
	textured_tentacles = build_textured_tentacles()
	rig_model_limbs(imported)
	for i in (0 if textured_tentacles else 4):
		var root := Node3D.new()
		var side := -1.0 if i < 2 else 1.0
		root.position = Vector3(side*.26,1.02+.37*(i%2),-.26)
		root.rotation.y = -side*PI*.5
		root.visible = imported_tentacles == null
		visual_rig.add_child(root)
		tentacles.append(root)
		var joint := root
		for segment in 3:
			var width := .12-.025*segment
			block(Vector3(0,0,-.17),Vector3(width,width,.36),"542878",false).reparent(joint,false)
			var next := Node3D.new()
			next.position.z = -.33
			joint.add_child(next)
			joint = next
	visual_rig.scale = Vector3.ONE * (float(profile.get_meta("visual_height",2.05)) / 2.05 if profile else 1.0)
	set_golem(false)
	animate(0.0,0.0)

func rig_model_limbs(model: Node3D):
	for spec in [
		["LeftLeg1",Vector3(0,-1,.5),["LeftLeggings1"]],
		["RightLeg1",Vector3(0,-1,-.5),["RightLeggings1"]],
		["LeftArm1",Vector3(0,.72,1.15),["LeftPauldron1"]],
		["RightArm1",Vector3(0,.72,-1.15),["RightPauldron1"]]
	]:
		var limb := model.find_child(spec[0],true,false) as Node3D
		if limb == null:
			return
		var parent := limb.get_parent()
		var pivot := Node3D.new()
		parent.add_child(pivot)
		pivot.position = spec[1]
		for name in [spec[0]]+spec[2]:
			var piece := parent.get_node_or_null(NodePath(name)) as Node3D
			if piece:
				piece.reparent(pivot,false)
				piece.position -= pivot.position
		model_limbs.append(pivot)

func build_textured_tentacles() -> bool:
	if imported_tentacles == null:
		return false
	var meshes := imported_tentacles.find_children("*","MeshInstance3D",true,false)
	if meshes.size() != 1:
		return false
	var source := meshes[0] as MeshInstance3D
	if source.mesh.get_surface_count() != 1:
		return false
	var source_transform := Transform3D.IDENTITY
	var part: Node3D = source
	while part != visual_rig:
		source_transform = part.transform * source_transform
		part = part.get_parent_node_3d()
	var data: Array = source.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	if indices.is_empty():
		return false
	# The authored mesh packs four parallel tentacles along +X.
	# Split their indexed faces by the two rows and columns around the roots.
	var groups: Array[PackedInt32Array] = [PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
	for i in range(0,indices.size(),3):
		var center := (vertices[indices[i]]+vertices[indices[i+1]]+vertices[indices[i+2]])/3.0
		var slot := (2 if center.z < .065 else 0) + (1 if center.y > .015 else 0)
		groups[slot].append_array([indices[i],indices[i+1],indices[i+2]])
	for group in groups:
		if group.is_empty():
			return false
	for i in 4:
		var side := -1.0 if i < 2 else 1.0
		var pivot := Vector3(.133,.015+(.60 if i%2 else -.60),.065-side*.72)
		var anchor := Node3D.new()
		anchor.position = source_transform * pivot
		visual_rig.add_child(anchor)
		tentacles.append(anchor)
		var arrays := data.duplicate()
		arrays[Mesh.ARRAY_INDEX] = groups[i]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,source.get_active_material(0))
		var blade := MeshInstance3D.new()
		blade.mesh = mesh
		var basis := source_transform.basis.scaled_local(Vector3(.72,1,1))
		blade.transform = Transform3D(basis,-(basis*pivot))
		anchor.add_child(blade)
	imported_tentacles.hide()
	return true

func mesh_bounds(node: Node, parent_transform: Transform3D) -> AABB:
	# Ground and center the body without including the long back appendages.
	if node == imported_tentacles:
		return AABB()
	var transform := parent_transform
	if node is Node3D:
		transform *= node.transform
	var bounds: AABB = transform * (node as MeshInstance3D).get_aabb() if node is MeshInstance3D else AABB()
	for child in node.get_children():
		var child_bounds := mesh_bounds(child,transform)
		if child_bounds.has_surface():
			bounds = bounds.merge(child_bounds) if bounds.has_surface() else child_bounds
	return bounds

func animate(speed: float, delta: float):
	super.animate(speed,delta)
	tentacle_time = fposmod(tentacle_time+delta*(2.4+speed*.28),TAU)
	gait_phase = fposmod(gait_phase+delta*minf(speed,8.2)*2.15,TAU)
	gait_weight = move_toward(gait_weight,clampf(speed/walk_speed,0.0,1.0),delta*5.0)
	run_blend = move_toward(run_blend,smoothstep(walk_speed,run_speed,speed),delta*5.0)
	reach_blend = move_toward(reach_blend,1.0 if reaching else 0.0,delta*(4.0 if reaching else 3.2))
	var reach_pose := smoothstep(0.0,1.0,reach_blend)
	var stride := sin(gait_phase)*gait_weight
	var breath := sin(tentacle_time)*.018*(1.0-gait_weight)
	visual_rig.position.x = .024*cos(gait_phase)*gait_weight*(1.0-reach_pose)
	visual_rig.position.y = breath-stride*stride*lerpf(.022,.044,run_blend)
	visual_rig.rotation.x = -(.025*gait_weight+.125*run_blend)-.16*reach_pose
	visual_rig.rotation.y = (.095*stride+.038*sin(tentacle_time))*(1.0-reach_pose)
	visual_rig.rotation.z = (stride*lerpf(.065,.043,run_blend)+breath*.65)*(1.0-reach_pose)
	if active_outfit and active_outfit.visible:
		active_outfit.pose(stride,tentacle_time,reach_pose,run_blend)
		return
	for i in model_limbs.size():
		var direction := 1.0 if i in [0,3] else -1.0
		var swing := lerpf(.38,.48,run_blend) if i<2 else lerpf(.24,.37,run_blend)
		model_limbs[i].rotation.z = stride*direction*swing*(1.0-reach_pose)
	if imported_tentacles and not textured_tentacles:
		imported_tentacles.visible = reach_blend < .12
	for i in tentacles.size():
		var joint := tentacles[i]
		var side := -1.0 if i < 2 else 1.0
		if textured_tentacles:
			var wave := sin(tentacle_time*2.0+i*.88)
			var fan := PI*.43-.12*gait_weight-.44*run_blend
			joint.rotation.y = lerpf(-side*fan,-side*(PI-.24),reach_pose)+wave*lerpf(.13,.045,reach_pose)
			var pitch := .17 if i%2 else -.19
			joint.rotation.x = lerpf(pitch+stride*side*.15,-.06,reach_pose)+wave*.095+.07*run_blend*sin(gait_phase-.6+i*.45)
			joint.rotation.z = sin(tentacle_time+i*.65)*.09
			joint.scale.z = 1.0+.17*reach_pose
			continue
		joint.visible = imported_tentacles == null or reach_blend >= .12
		joint.rotation.y = lerpf(-side*(PI*.5-minf(speed*.045,.3)),-side*(PI+.25),reach_blend)
		joint.rotation.x = lerpf(.15 if i%2 else -.15,-.13,reach_blend)
		for segment in 3:
			joint = joint.get_child(1)
			joint.rotation.x = sin(tentacle_time+i*.7+segment*.9)*lerpf(.33,.12,reach_blend)

func pose_attack(progress: float):
	var swing := strike_weight(progress)
	visual_rig.rotation.x -= .12*swing
	visual_rig.rotation.y -= swing*.25
	limbs[3].rotation.x -= swing*1.8
	if active_outfit and active_outfit.visible: active_outfit.swing(1.5*swing)
	if model_limbs.size() == 4:
		model_limbs[3].rotation.z -= swing*.78

func animate_idle_preview(delta: float):
	super.animate_idle_preview(delta)
	if active_outfit and active_outfit.visible and wave_time>0: active_outfit.swing(2.2*sin(PI*wave_time/1.2))
	if wave_time>0 and model_limbs.size()==4:
		model_limbs[3].rotation.z -= 2.2*sin(PI*wave_time/1.2)

var golem_armor: Node3D

func set_golem(active: bool):
	if not is_instance_valid(golem_armor):
		golem_armor = Node3D.new()
		visual_rig.add_child(golem_armor)
		for data in [[Vector3(0,1.12,0),Vector3(.83,.72,.53)], [Vector3(0,1.64,0),Vector3(.49,.43,.51)], [Vector3(-.55,1.22,0),Vector3(.37,.57,.47)], [Vector3(.55,1.22,0),Vector3(.37,.57,.47)]]:
			block(data[0],data[1],"4d385b",false).reparent(golem_armor,false)
		block(Vector3(0,1.65,.27),Vector3(.31,.08,.04),"e46cff",false,true).reparent(golem_armor,false)
		block(Vector3(0,1.12,.28),Vector3(.12,.33,.04),"b34de5",false,true).reparent(golem_armor,false)
	golem_armor.visible = active
	scale.x = 1.27 if active else 1.0
	scale.z = scale.x

var active_outfit: Node3D

var outfits := {}

func apply_skin(index: int):
	if index in [3,4] and not outfits.has(index):
		var outfit: Node3D = preload("res://characters/AzureClassic.gd").new() if index == 3 else preload("res://characters/Traffic.gd").new()
		visual_rig.add_child(outfit)
		outfit.setup()
		outfit.pose(0,tentacle_time,0,0)
		outfits[index] = outfit
	active_outfit = outfits.get(index)
	if not outfits.is_empty():
		for child in visual_rig.get_children():
			if child != golem_armor:
				child.visible = child == active_outfit if active_outfit else child not in outfits.values()
	super.apply_skin(0 if active_outfit else index)
