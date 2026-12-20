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
	build_work_areas()

func build_work_areas():
	for origin in [Vector3(-50,0,-27),Vector3(48,0,-31),Vector3(-44,0,36),Vector3(47,0,31)]:
		block(origin+Vector3(0,.55,0),Vector3(2.8,1.1,.88),"66737b")
		block(origin+Vector3(0,1.15,0),Vector3(2.94,.12,1),"818c89",false)
		block(origin+Vector3(-.8,1.37,0),Vector3(.6,.32,.17),"486a66",false)
		block(origin+Vector3(1.6,1.16,2.8),Vector3(1.35,2.32,.92),"53626a")
		supply_crate(origin+Vector3(-1.7,0,2.6))
		beacon(origin+Vector3(-2.2,0,-1.15),"a4d3ff")

	for point in [Vector3(-10,0,-37),Vector3(10,0,-16),Vector3(-12,0,29),Vector3(13,0,49)]:
		block(point+Vector3.UP*.55,Vector3(3.8,1.1,.7),"555d64")
		block(point+Vector3.UP*1.12,Vector3(3.66,.04,.56),"d3a75d",false)

func footprint() -> Vector2:
	return Vector2(160,132)
