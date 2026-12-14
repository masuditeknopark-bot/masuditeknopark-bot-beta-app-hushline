extends RefCounted

const Pieces := preload("res://scripts/Set.gd")

static func build(effect: StringName) -> Node3D:
	var model := Pieces.new()
	match effect:
		&"courier":
			model.block(Vector3(0,.39,0),Vector3(.48,.3,.54),"333747",false)
			model.block(Vector3(0,.56,0),Vector3(.36,.1,.42),"cf6e33",false)
			model.block(Vector3(0,.45,.29),Vector3(.26,.054,.03),"ffb348",false,true)
			for side in [-1,1]:
				model.block(Vector3(side*.21,.16,0),Vector3(.14,.24,.48),"151925",false)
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
	return model
