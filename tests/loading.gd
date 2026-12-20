extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	var screen = current_scene
	var previous := 0.0
	var deadline := Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if not is_instance_valid(screen):
			assert(current_scene.name=="Main")
			assert(current_scene.has_meta("startup_assets"))
			assert(previous==100)
			for tick in 12:
				await process_frame
			current_scene.queue_free()
			await process_frame
			print("PASS loading reached lobby")
			quit()
			return
		assert(not screen.failed and screen.bar.value>=previous)
		previous = screen.bar.value
	quit(1)
