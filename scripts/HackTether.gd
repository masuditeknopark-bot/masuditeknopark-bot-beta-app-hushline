extends "res://scripts/Set.gd"

var bundle := Node3D.new()
var age := 0.0

func _ready():
	add_child(bundle)
	for i in 3:
		var blade := Node3D.new()
		bundle.add_child(blade)
		blade.position = Vector3((i-1)*.155,.09 if i==1 else -.055,.08*i)
		blade.rotation.z = (i-1)*.48
		for piece in [
			block(Vector3(0,0,.54),Vector3(.055,.055,.47),"151824",false),
			block(Vector3(0,0,.31),Vector3(.35,.075,.09),"080e19",false),
			block(Vector3(0,0,-.21),Vector3(.115,.07,1.01),"101721",false),
			block(Vector3(0,.038,-.17),Vector3(.02,.008,.82),"13ba39",false,true)]:
			piece.reparent(blade,false)
		var point := MeshInstance3D.new()
		var tip := CylinderMesh.new()
		tip.top_radius = 0
		tip.bottom_radius = .077
		tip.height = .31
		tip.radial_segments = 4
		point.mesh = tip
		point.material_override = materials["101721false"]
		point.rotation.x = -PI/2
		point.position.z = -.86
		blade.add_child(point)
	_process(0)

func _process(delta: float):
	age += delta
	# Network snapshots encode the full cast length in the parent's Z scale.
	var length := maxf(.001,scale.z)
	bundle.scale.z = 1.0/length
	bundle.position.z = .5-minf(1.0,age/minf(.16,length/95.0))
	bundle.rotation.z = age*12.0
