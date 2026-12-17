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

func animate(speed: float, delta: float):
	phase += delta * speed * 2.2
	for i in limbs.size():
		limbs[i].rotation.x = sin(phase)*minf(.7,speed*.12)*(1 if i in [0,3] else -1)

var stun_blend := 0.0
var stun_sway := 0.0

func animate_stun(stunned: bool, delta: float):
	stun_blend = move_toward(stun_blend,1.0 if stunned else 0.0,delta*7.0)
	stun_sway = fmod(stun_sway+delta*8.5,TAU) if stunned else 0.0
	rotation.x = .43*stun_blend
	rotation.z = (.13+sin(stun_sway)*.12)*stun_blend
