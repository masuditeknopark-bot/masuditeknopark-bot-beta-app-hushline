extends StaticBody3D

const Model := preload("res://assets/generator.glb")
const LAYERS := 5
var fake := false
var kind := 0
var progress := 0
var sign_label: Label3D
var held := 0.
var segments: Array[MeshInstance3D] = []

func _ready():
	var hitbox := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.91,1.33,1.12)
	hitbox.shape = box
	hitbox.position.y = .665
	add_child(hitbox)
	if DisplayServer.get_name() == "headless": return
	var model := Model.instantiate()
	model.position = Vector3(.02,.666,0)
	add_child(model)
	sign_label = Label3D.new()
	sign_label.position.y = 1.62
	sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_label.font_size = 38
	sign_label.outline_size = 9
	sign_label.visibility_range_end = 22
	add_child(sign_label)
	for i in LAYERS:
		var led := block(Vector3((i-2)*.253,.975,.516),Vector3(.23,.08,.024),"4b2128")
		led.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		segments.append(led)
	if fake:
		for i in 5:
			var stain := block(Vector3(-.23+.072*i,.56,.434),Vector3(.048,.29,.032),"100d16")
			stain.rotation.z = .16*sin(i*2.)
	update_display()

func block(pos: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = BoxMesh.new()
	part.mesh.size = dimensions
	part.material_override = StandardMaterial3D.new()
	part.material_override.albedo_color = tint
	part.position = pos
	add_child(part)
	return part

func update_display():
	if not sign_label: return
	sign_label.text = "GEN  %d / %d" % [progress,LAYERS]
	sign_label.modulate = Color("81efbd") if progress == LAYERS else Color("ffdfae")
	var lit := Color("b0cf53") if fake else Color("4ff39c")
	for i in segments.size():
		segments[i].material_override.albedo_color = lit if i < progress else Color("742c37")

func accessible(point: Vector3) -> bool:
	var p := to_local(point)
	return absf(p.y) < .85 and Vector2(p.x,p.z).length() <= 2.15 and (p.z >= -.48 or absf(p.x) > 1.0 and absf(p.z) <= .65)
