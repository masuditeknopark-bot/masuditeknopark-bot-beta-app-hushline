extends "res://UI/LoadingPanel.gd"

const MAIN := "res://scenes/Main.tscn"
const SHADERS := ["ground_studs", "reveal", "rochas_wood"]
var preview: SubViewport
var cache: Array[Resource] = []
var failed := false

func _ready():
	super._ready()
	start.call_deferred()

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
	# Android loads models on demand to avoid holding the whole roster at lobby startup.
	if not OS.has_feature("android"):
		await warm_up()
		if failed:
			return
	update_progress("Opening lobby",95)
	await frame()
	var lobby := scene.instantiate()
	if not cache.is_empty():
		lobby.set_meta("startup_assets",cache)
	get_tree().root.add_child(lobby)
	get_tree().current_scene = lobby
	update_progress("Ready",100)
	await frame()
	queue_free()

func warm_up():
	preview = SubViewport.new()
	add_child(preview)
	preview.size = Vector2i(192,192)
	preview.own_world_3d = true
	preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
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
