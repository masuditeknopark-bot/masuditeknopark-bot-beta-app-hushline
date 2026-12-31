extends SceneTree

func _initialize():
	var music := preload("res://audio/TerrorMusic.gd").new()
	var cases := [
		[55.0,"Noli","","noli_phase1.mp3"],
		[40.9,"Noli","","noli_phase2.mp3"],
		[22.0,"Noli","","noli_phase3.mp3"],
		[16.0,"Noli","","noli_chase.mp3"],
		[55.0,"c00lkidd","","c00lkidd_phase1.mp3"],
		[40.9,"1x1x1x1","","1x1x1x1_phase2.mp3"],
		[22.0,"1x1x1x1","","1x1x1x1_phase3.mp3"],
		[40.9,"c00lkidd","","c00lkidd_phase2.mp3"],
		[22.0,"c00lkidd","","c00lkidd_phase3.mp3"],
		[16.0,"c00lkidd","","c00lkidd_chase.ogg"],
		[55.0,"whimsical","","whimsical_phase1.mp3"],
		[40.9,"whimsical","","whimsical_phase2.mp3"],
		[22.0,"whimsical","","whimsical_phase3.mp3"],
		[16.0,"whimsical","","whimsical_chase.mp3"],
		[1.0,"whimsical","007n7","lms_plead.mp3"],
		[55.0,"p4rtypwny","","p4rtypwny_phase1.mp3"],
		[40.9,"p4rtypwny","","p4rtypwny_phase2.mp3"],
		[22.0,"p4rtypwny","","p4rtypwny_phase3.mp3"],
		[16.0,"p4rtypwny","","p4rtypwny_chase.mp3"],
		[1.0,"p4rtypwny","007n7","lms_plead.mp3"],
		[55.0,"Hacklord","","hacklord_phase1.mp3"],
		[40.9,"Hacklord","","hacklord_phase2.mp3"],
		[22.0,"Hacklord","","hacklord_phase3.mp3"],
		[16.0,"Hacklord","","hacklord_chase.mp3"],
		[1.0,"Hacklord","007n7","lms_default.mp3"],
		[115.0,"Azure","","azure_phase1.mp3"],
		[44.0,"Azure","","azure_phase2.mp3"],
		[32.0,"Azure","","azure_chase.mp3"],
		[1.0,"Azure","Caretaker","lms_caretaker.mp3"],
		[1.0,"c00lkidd","Noob","lms_noob.mp3"],
		[INF,"c00lkidd","007n7","lms_plead.mp3"],
		[INF,"Azure","007n7","lms_default.mp3"],
		[INF,"c00lkidd","Deivy","lms_default.mp3"],
		[1.0,"1x1x1x1","Soldier","lms_soldier.mp3"],
	]
	for item in cases:
		music.update_music(item[0],false,0.0,item[1],item[2])
		assert(music.current_track == "res://audio/"+item[3])
		assert(ResourceLoader.exists(music.current_track))
	music.update_music(1.0,true,0.0,"Azure","silent")
	assert(music.current_track.is_empty())
	music.update_music(INF,false,0.0)
	assert(music.current_track.is_empty())
	music.free()
	print("PASS killer phases and LMS track priority")
	quit()
