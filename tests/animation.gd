extends SceneTree

func _initialize():
	for profile in preload("res://characters/Roster.gd").PROFILES:
		var model = load(profile.get_meta("model")).new()
		root.add_child(model)
		model.dress(profile)
		model.preview_wave()
		for i in 180:
			if i < 30:
				model.animate_idle_preview(1.0/60)
			else:
				model.animate(profile.get_meta("run") if i<120 else 0.0,1.0/60)
				if model.has_method("pose_attack"):
					model.pose_attack(clampf((i-60)/30.0,0,1))
			assert(model.limbs.size()==4)
			for limb in model.limbs:
				assert(limb.transform.is_finite())
		print("PASS animation ",profile.resource_name)
		model.free()
	quit()
