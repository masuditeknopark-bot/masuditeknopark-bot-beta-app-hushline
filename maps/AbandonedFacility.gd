extends "res://maps/GlassHouse.gd"

func build_layout():
	for point in [Vector3(-36,0,-28),Vector3(33,0,-31),Vector3(-30,0,37),Vector3(31,0,31)]:
		pavilion(point,Vector2(17,12),"LABORATORIUM" if point.z<0 else "GUDANG")
		for x in [-5.0,0.0,5.0]:
			block(point+Vector3(x,.65,9),Vector3(2.3,1.3,2.1),"53545f")
	for x in [-22,22]:
		for z in [-48,-27,-6,15,44]:
			block(Vector3(x,1.32,z),Vector3(.55,2.64,11),"3f4652")
	avenue(Vector3(0,.014,0),Vector3(12,.025,112))
	avenue(Vector3(0,.014,18),Vector3(130,.025,5))
