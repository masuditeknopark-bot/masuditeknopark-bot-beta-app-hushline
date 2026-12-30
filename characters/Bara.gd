extends "res://characters/Traveler.gd"

const Builder := preload("res://characters/DemonMesh.gd")
const INK := Builder.INK
const RED := Builder.RED
const FIRE := Builder.FIRE
const WINE := Builder.WINE
const WHITE := Builder.WHITE

var cache: Dictionary = {}
var face: Node3D
var cape: Node3D
var wings: Array[Node3D] = []
var elapsed := 0.0

func dress(_profile: Resource):
	if is_inside_tree():
		var root := get_tree().root
		if not root.has_meta("c00lkidd_meshes"):
			root.set_meta("c00lkidd_meshes",{})
		cache = root.get_meta("c00lkidd_meshes")
	part("Torso",Vector3.ZERO,torso)
	face = part("Mask",Vector3(0,1.68,0),mask)
	cape = part("Cape",Vector3(0,1.45,-.255),mantle)
	for side in [-1,1]:
		var suffix := "Left" if side < 0 else "Right"
		limbs.append(part("Boot"+suffix,Vector3(.18*side,.76,0),boot.bind(side)))
		limbs.append(part("Arm"+suffix,Vector3(.487*side,1.39,0),arm.bind(side)))
		wings.append(part("Cards"+suffix,Vector3(.3*side,1.52,-.38),cards.bind(side)))
	animate(0,0)
	apply_skin(0)

func part(key: String, offset: Vector3, build: Callable) -> MeshInstance3D:
	if not cache.has(key):
		var builder := Builder.new()
		build.call(builder)
		cache[key] = builder.finish()
	var node := MeshInstance3D.new()
	node.name = key
	node.position = offset
	node.mesh = cache[key]
	add_child(node)
	return node

func signboard(p: Vector3, caption: String):
	# Fit the lobby name in the opening between both horns.
	super.signboard(Vector3(p.x,2.092,p.z),caption)
	var label := get_child(-1) as Label3D
	label.pixel_size = .0038
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func _process(delta: float):
	elapsed += delta
	face.rotation.z = -.09+.05*sin(elapsed*2.1)
	face.rotation.y = .11*sin(elapsed*1.6)
	cape.rotation.x = .08+.055*sin(elapsed*2.5)+.36*gait_mix
	for i in wings.size():
		wings[i].position.y = 1.52+.047*sin(elapsed*2.7+1.7*i)
		wings[i].rotation.z = sin(elapsed*1.9+i)*(.08+.12*gait_mix)
		wings[i].rotation.y = cos(elapsed*1.6+i)*.1

func animate(speed: float, delta: float):
	super.animate(speed,delta)
	var sprint := smoothstep(3.6,6.3,pace)
	var recoil := sin(phase-.32)*gait_mix
	limbs[1].rotation.x -= .17*recoil
	limbs[3].rotation.y -= .12*recoil
	limbs[1].rotation.z -= .03+.13*sprint
	limbs[3].rotation.z += .05
	limbs[3].rotation.x -= .13
	face.position.y = 1.68+.016*sin(breathing)-.035*pow(sin(phase)*gait_mix,2)
	face.rotation.x = .11*gait_mix+.075*sprint+.045*sin(breathing-.33)
	cape.rotation.z = .14*sin(phase-.8)*gait_mix+.024*sin(breathing-.65)

func animate_idle_preview(delta: float):
	super.animate_idle_preview(delta)
	if preview_blade:
		# Turn the blade out of the camera axis while posing on the lobby platform.
		limbs[3].rotation.y += .43
		limbs[3].rotation.x += .27
		limbs[3].rotation.z += .08

func pose_attack(progress: float):
	var strike := smoothstep(.25,.375,progress)*(1.0-smoothstep(.375,1.0,progress))
	var charge := smoothstep(0,.25,progress)*(1.0-smoothstep(.25,.375,progress))
	limbs[3].rotation.x += charge*.84-strike*1.69
	limbs[3].rotation.z += charge*.72-strike*.34
	limbs[1].rotation.x += strike*.46-charge*.42
	face.rotation.x += .18*strike-.09*charge
	cape.rotation.z += .19*charge-.23*strike

func torso(b: Builder):
	b.plate(Vector3(0,1.085,0),Vector3(.664,.67,.4),Color("67051b"))
	b.plate(Vector3(0,.795,0),Vector3(.686,.1,.43),INK)
	b.plate(Vector3(0,1.38,0),Vector3(.765,.113,.445),INK)
	var words := ["C00LKIDD","JOIN","NOW!"]
	for row in 3:
		var word: String = words[row]
		var width := .087 if row==0 else .118
		for i in word.length():
			var x := (i-(word.length()-1)*.5)*width
			var pos := Vector3(x,1.24-.168*row,.239-absf(x)*.026)
			b.tile(pos,Vector2(width*.96,.15 if row==0 else .141),word[i],
				Vector3(0,x*.37,sin(i*15+row)*.077))

func mask(b: Builder):
	b.plate(Vector3.ZERO,Vector3(.507,.456,.455),INK)
	b.plate(Vector3(0,.206,0),Vector3(.531,.076,.47),Color("520428"))
	for side in [-1,1]:
		var root := Vector3(.22*side,.129,-.009)
		b.thorn([root,Vector3(.395*side,.255,-.055),Vector3(.428*side,.406,-.02),
			Vector3(.334*side,.63,.033)],[.147,.113,.073,0])
		b.thorn([root,Vector3(.45*side,.129,-.225)],[.105,0])
		# Thin scarlet ridges separate the horns from dark scenery.
		b.thorn([Vector3(.314*side,.239,.049),Vector3(.368*side,.387,.024),
			Vector3(.334*side,.63,.033)],[.013,.013,0],true)
		b.thorn([Vector3(.2*side,-.157,.02),Vector3(.447*side,-.052,-.116)],[.09,0])
		b.tile(Vector3(.333*side,.224,.077),Vector2(.116,.092),"eye",
			Vector3(.12,side*.36,.71*side))
	# Two offset facets make the spiral eye and serrated grin meet at a broken seam.
	for side in [-1,1]:
		var frame := Transform3D(Basis.from_euler(Vector3(0,.315*side,side*.055))
			.scaled_local(Vector3(.026,.033,1)),Vector3(.126*side,-.017,.276))
		b.panel(frame,5.1,0,FIRE)
		b.panel(frame,4.85,.002,Color("31041a") if side==1 else INK)
		var eye := [1,6,3,8,6,8,9,6,6,5,3,5,1,6] if side==1 else [8,5,5,4,2,5,2,7,4,9,7,9,9,7,7,6,5,7,6,8]
		var mouth := [0,2,2,4,3,2,5,4,6,3,8,5,9,4,7,2,4,1,0,1] if side==1 else [1,4,2,2,5,1,10,1,6,2,3,2,1,4]
		for path in [eye,mouth]:
			b.stroke(frame,path,.87,RED,.003)
			b.stroke(frame,path,.33,WHITE,.004)
		if side==1:
			b.stroke(frame,[5,7,5,6],1.3,WHITE,.005)

func arm(b: Builder, side: int):
	b.plate(Vector3(0,-.311,0),Vector3(.272,.68,.33),Color("710620"))
	b.plate(Vector3(0,-.049,0),Vector3(.342,.255,.433),INK)
	b.plate(Vector3(0,-.398,0),Vector3(.306,.262,.372),WINE)
	b.plate(Vector3(0,-.628,0),Vector3(.281,.188,.343),INK)
	b.thorn([Vector3(.09*side,-.086,-.056),Vector3(.281*side,.092,-.172)],[.147,0])
	b.tile(Vector3(0,-.053,.222),Vector2(.247,.175),"teeth" if side<0 else "D",Vector3(0,0,.12*side))
	b.tile(Vector3(side*.159,-.391,.012),Vector2(.182,.21),"eye",Vector3(0,side*PI*.5,0))
	b.tile(Vector3(0,-.39,.194),Vector2(.2,.219),"@" if side<0 else "K",Vector3(0,0,-.09*side))
	for i in [-1,1]:
		b.thorn([Vector3(i*.084,-.664,0),Vector3(i*.112,-.798,.025),Vector3(i*.087,-.882,.127)],[.06,.033,0])
	if side==1:
		# A jagged bolt of red light travelling along the attacking hand.
		var p := Vector3(0,-.525,.191)
		for i in 4:
			var q := p+Vector3(.033,-.154,.109+.043*(i%2))
			b.thorn([p,p.lerp(q,.31),q],[.019,.061-.009*i,0],true)
			p = q

func boot(b: Builder, side: int):
	b.plate(Vector3(0,-.33,0),Vector3(.313,.67,.336),Color("480517"))
	b.plate(Vector3(0,-.208,.016),Vector3(.325,.285,.369),INK)
	b.plate(Vector3(0,-.581,.038),Vector3(.33,.319,.409),WINE)
	b.plate(Vector3(0,-.681,.043),Vector3(.336,.124,.435),INK)
	b.tile(Vector3(0,-.219,.208),Vector2(.245,.2),"eye" if side<0 else "grin",Vector3(0,0,-.14*side))
	b.tile(Vector3(0,-.532,.252),Vector2(.205,.154),"cross" if side<0 else "eye",Vector3(0,0,.091*side))

func cards(b: Builder, side: int):
	var icons := ["@","eye","grin","cross","0","teeth","!","C","eye","grin"]
	for i in 10:
		var j := i if side>0 else 9-i
		var angle := .039+.243*(i%5)
		var reach := (.81 if i<5 else .529)+.073*sin(j*36)
		var size := .124 if i<5 else .186
		var p := Vector3(side*reach*cos(angle),reach*sin(angle),-.08*cos(i*1.4))
		b.tile(p,Vector2(size*(1+.29*cos(j)),size*.83),icons[j],
			Vector3(cos(i)*.23,side*.205,(angle-.48)*side),true)

func mantle(b: Builder):
	for i in range(-3,4):
		var x := i*.14
		var length := 1.173+.157*cos(i*3.4)-absf(x)*.47
		var a := Vector3(x-.07,-.012,0)
		var c := Vector3(x+.07,-.012,0)
		var tip := Vector3(1.93*x,-length,-.212-.1*cos(i))
		var left := Vector3((x-.07)*1.427,-.484,-.132)
		var right := Vector3((x+.07)*1.427,-.484,-.132)
		var mid := left.lerp(right,.5)
		var crease := a.lerp(c,.064)
		var fold := left.lerp(right,.064)
		b.quad(a,crease,fold,left,Color("960322"))
		b.quad(crease,c,right,fold,INK if i%2 else Color("270319"))
		var inner_tip := tip.lerp(mid,.095)
		var seam := right.lerp(left,.064)
		b.quad(left,fold,inner_tip,tip,RED)
		b.quad(right,seam,inner_tip,tip,RED)
		b.tri(fold,seam,inner_tip,INK)
	b.tile(Vector3(0,-.29,-.103),Vector2(.355,.298),"grin",Vector3(-.27,PI,.056))

const SKIN_PATHS := {3:"res://assets/whimiscal.glb",4:"res://assets/p4rtypwny.glb"}
var original_parts := {}
var costumes := {}
var preview_blade := false

func apply_skin(index: int):
	set_meta("p4rtypwny", index == 4)
	set_meta("ready_or_not", index != 0 and index != 4)
	if original_parts.is_empty():
		for part_node in get_children():
			if part_node is MeshInstance3D:
				original_parts[part_node] = part_node.mesh
	for parts in costumes.values():
		for part_node in parts:
			part_node.hide()
	for part_node in original_parts:
		part_node.mesh = original_parts[part_node]
	var costume_index := index if SKIN_PATHS.has(index) else 0
	preview_blade = costume_index == 0
	if not costumes.has(costume_index):
		costumes[costume_index] = preload("res://characters/MilestoneModel.gd").attach(self, preload("res://assets/milestone_4_c00lkidd_new.glb"), true) if costume_index == 0 else attach_costume(costume_index)
	super.apply_skin(index if costume_index == 0 else 0)
	for part_node in original_parts:
		part_node.mesh = null
	for part_node in costumes[costume_index]:
		part_node.show()

func attach_costume(index: int) -> Array:
	var imported = load(SKIN_PATHS[index]).instantiate()
	add_child(imported)
	var parts := []
	var factor := 31.0 if index == 3 else 32.8
	var mount := Transform3D(Basis(Vector3.UP,PI/2)*factor,Vector3.UP*1.13)
	for item in imported.find_children("*","MeshInstance3D",true,false):
		var key: String = item.name.get_slice("_",0)
		var joint: Node3D = self
		if key.begins_with("Left"):
			joint = limbs[0 if "Leg" in key or "Shoe" in key else 1]
		elif key.begins_with("Right"):
			joint = limbs[2 if "Leg" in key or "Shoe" in key else 3]
		elif key in ["Firebrand1","Chainsaw1"]:
			joint = limbs[3]
		elif key == "Knife1":
			joint = limbs[1]
		elif key.begins_with("Head") or key.begins_with("Hat") or key.begins_with("Propeller") or key.begins_with("Partyhat") or key.begins_with("Pupil") or key in ["Tv1","Teeth1","Shards1","Burger1","Happyface1","Patty1"]:
			joint = face
		var local := mount * preload("res://characters/MilestoneModel.gd").relative_transform(item, self)
		if joint != self:
			local.origin -= joint.position
		item.reparent(joint,false)
		item.transform = local
		parts.append(item)
	imported.queue_free()
	return parts
