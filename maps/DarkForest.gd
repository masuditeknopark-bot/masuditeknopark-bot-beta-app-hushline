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
