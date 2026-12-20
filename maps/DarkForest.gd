extends "res://maps/GlassHouse.gd"

func build_layout():
	for x in [-65,-48,-32,-16,13,29,46,64]:
		for z in [-50,-34,-18,3,22,40,55]:
			var shift := sin(x*1.6+z)*3
			tree(Vector3(x+shift,0,z),1.35+absf(shift)*.2)
	for point in [Vector3(-36,0,-26),Vector3(35,0,29)]:
		pavilion(point,Vector2(10,8),"POS PENJAGA")
		supply_crate(point+Vector3(4,0,7))
	for point in [Vector3(-51,0,17),Vector3(27,0,-36),Vector3(13,0,36)]:
		cover(point,true)
	avenue(Vector3(0,.014,0),Vector3(4,.025,114))
	avenue(Vector3(0,.014,30),Vector3(130,.025,4))
	build_camps()

func build_camps():
	for camp in [Vector3(-56,0,-13),Vector3(44,0,-21),Vector3(-23,0,46)]:
		avenue(camp+Vector3.UP*.015,Vector3(7,.025,6))
		var log := block(camp+Vector3(-2,.28,0),Vector3(.65,.56,3.6),"594231")
		log.rotation.y = .23
		block(camp+Vector3(1,.29,1.65),Vector3(2.4,.58,.48),"594231")
		for offset in [Vector3(.7,0,-1.6),Vector3(2,0,-1.5)]:
			supply_crate(camp+offset)
		beacon(camp+Vector3(0,0,2.1),"ffb977")

	for point in [Vector3(-12,0,-40),Vector3(19,0,17),Vector3(52,0,48),Vector3(-49,0,34)]:
		block(point+Vector3.UP*.36,Vector3(2.5,.72,1.3),"45554d").rotation.y = .25

func footprint() -> Vector2:
	return Vector2(160,132)
