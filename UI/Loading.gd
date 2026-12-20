extends CanvasLayer

const MAIN := "res://scenes/Main.tscn"
const SHADERS := ["ground_studs", "reveal", "rochas_wood"]
var status := Label.new()
var bar := ProgressBar.new()
var preview := SubViewport.new()
var cache: Array[Resource] = []
var failed := false

func _ready():
	var background := ColorRect.new()
	background.color = Color("0c0910")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	background.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	center.add_child(box)
	var logo := preload("res://lobby/Wordmark.gd").new()
	logo.loading = true
	box.add_child(logo)
	bar.custom_minimum_size = Vector2(448,6)
	bar.show_percentage = false
	for key in ["background","fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("392431") if key=="background" else Color("ff475c")
		bar.add_theme_stylebox_override(key,style)
	box.add_child(bar)
	status.add_theme_color_override("font_color",Color("dbc2c4"))
	box.add_child(status)
	update_progress("Loading assets",0)
	start.call_deferred()

func update_progress(title: String, percent: float):
	bar.value = percent
	status.text = "%s   /   %d%%" % [title,percent]

func frame():
	if DisplayServer.get_name()=="headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw

func fail(path: String):
	failed = true
	push_error("Loading failed: "+path)
	status.text = "Loading failed  /  "+path.get_file()
	var retry := Button.new()
	retry.text = "Retry"
	retry.custom_minimum_size.y = 56
	status.get_parent().add_child(retry)
	retry.pressed.connect(func(): get_tree().reload_current_scene())

func fetch(path: String) -> Resource:
	if ResourceLoader.load_threaded_request(path)!=OK:
		fail(path)
		return null

	while true:
		var state := ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			var asset := ResourceLoader.load_threaded_get(path)
			cache.append(asset)
			return asset
		if state!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			fail(path)
			return null
		await get_tree().process_frame
	return null

func render_sample(sample: Node3D):
	preview.add_child(sample)
	preview.render_target_update_mode = SubViewport.UPDATE_ONCE
	await frame()
	sample.free()

func start():
	await frame()
	var scene := load(MAIN) as PackedScene
	if not scene:
		fail(MAIN)
	if failed:
		return
	preview.size = Vector2i(192,192)
	preview.own_world_3d = true
	preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(preview)
	var camera := Camera3D.new()
	preview.add_child(camera)
	camera.position = Vector3(0,1.2,3.3)
	preview.add_child(DirectionalLight3D.new())
	var roster = await fetch("res://characters/Roster.gd")
	if failed:
		return
	var profiles: Array = roster.PROFILES
	var total := profiles.size()+SHADERS.size()+1
	var done := 0
	for profile in profiles:
		update_progress("Preparing "+profile.resource_name,40+55.0*done/total)
		var script = await fetch(profile.get_meta("model"))
		if failed:
			return
		var actor = script.new()
		preview.add_child(actor)
		actor.dress(profile)
		actor.scale = Vector3.ONE * (2.15 / float(profile.get_meta("visual_height",2.15)))
		actor.animate(0.0,0.0)
		preview.render_target_update_mode = SubViewport.UPDATE_ONCE
		await frame()
		actor.free()
		done += 1
	update_progress("Preparing environment",40+55.0*done/total)
	var tree := await fetch("res://assets/rochas313_nosoi_tree.glb") as PackedScene
	if failed:
		return
	var visual = await fetch("res://scripts/RochasVisual.gd")
	if failed:
		return
	await render_sample(visual.fit_model(tree,Vector3(0,2.4,0)))
	for shader_name in SHADERS:
		done += 1
		update_progress("Preparing shaders",40+55.0*done/total)
		var material := ShaderMaterial.new()
		material.shader = await fetch("res://assets/"+shader_name+".gdshader")
		if failed:
			return
		var sample := MeshInstance3D.new()
		sample.mesh = BoxMesh.new()
		sample.material_override = material
		sample.position.y = 1.2
		await render_sample(sample)
	preview.free()
	update_progress("Opening lobby",95)
	await frame()
	var lobby := scene.instantiate()
	# Keep dynamically loaded models available while the lobby owns the match.
	lobby.set_meta("startup_assets",cache)
	get_tree().root.add_child(lobby)
	get_tree().current_scene = lobby
	update_progress("Ready",100)
	await frame()
	queue_free()
