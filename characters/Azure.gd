extends "res://characters/Traveler.gd"

# Original low-poly character model, with animated limbs compatible with the roster.
func dress(_profile: Resource):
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
	set_golem(false)

func pose_attack(progress: float):
	var swing := sin(clampf(progress,0,1)*PI)
	limbs[3].rotation.x -= swing*1.8

var golem_armor: Node3D

func set_golem(active: bool):
	if not is_instance_valid(golem_armor):
		golem_armor = Node3D.new()
		add_child(golem_armor)
		for data in [[Vector3(0,1.12,0),Vector3(.83,.72,.53)], [Vector3(0,1.64,0),Vector3(.49,.43,.51)], [Vector3(-.55,1.22,0),Vector3(.37,.57,.47)], [Vector3(.55,1.22,0),Vector3(.37,.57,.47)]]:
			block(data[0],data[1],"4d385b",false).reparent(golem_armor,false)
		block(Vector3(0,1.65,.27),Vector3(.31,.08,.04),"e46cff",false,true).reparent(golem_armor,false)
		block(Vector3(0,1.12,.28),Vector3(.12,.33,.04),"b34de5",false,true).reparent(golem_armor,false)
	golem_armor.visible = active
	scale.x = 1.27 if active else 1.0
	scale.z = scale.x
