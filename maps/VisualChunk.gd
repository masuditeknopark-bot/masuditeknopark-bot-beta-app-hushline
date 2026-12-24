extends MultiMeshInstance3D

# Keep transforms in RAM. Allocate an instance buffer only inside the camera's
# render distance plus a margin for shadows, movement and the half cell size.
var source: Mesh
var distant: Mesh
var transforms: Array[Transform3D] = []
var colors := PackedColorArray()
var next_check := 0.0

func _ready():
	refresh()
	next_check = float(get_index()%12)*.015

func _process(delta: float):
	next_check -= delta
	if next_check <= 0:
		next_check = .2
		refresh()

func refresh():
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var reach := camera.far + 55.0
	var distance := global_position.distance_squared_to(camera.global_position)
	var mesh := distant if distant and distance > 94.0*94.0 else source
	if multimesh:
		if multimesh.mesh != mesh:
			multimesh.mesh = mesh
		if distance > (reach+16.0)*(reach+16.0):
			multimesh = null
		return
	if distance > reach*reach: return
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_colors = true
	data.mesh = mesh
	data.instance_count = transforms.size()
	for i in transforms.size():
		data.set_instance_transform(i,transforms[i])
		data.set_instance_color(i,colors[i])
	multimesh = data
