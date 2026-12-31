extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	root.size=Vector2i(1280,720)
	var guide=preload("res://UI/AbilityGuide.gd").new()
	root.add_child(guide)
	var roster=preload("res://characters/Roster.gd").PROFILES
	for lang in 3:
		guide.Prefs.data["language"]=lang
		guide.open_for(10,roster[10])
		await process_frame
		guide.wiki_button.pressed.emit()
		await process_frame
		assert(guide.wiki_text.size.x >= 500 and guide.wiki_text.get_content_height() > guide.wiki_text.size.y)
		for skill in ["Hallucinations","Prankster","Stab","Void Rush","Nova","Observant"]:
			assert(skill in guide.wiki_text.text)
		assert(guide.wiki_text.visible and "Prankster" in guide.wiki_text.text and guide.visible)
		await process_frame
		guide.wiki_button.pressed.emit()
		assert(not guide.dialog_text.is_empty() and not guide.wiki_text.visible)
		guide.hide()
		guide.open_for(0,roster[0])
		assert(not guide.wiki_button.visible)
		guide.hide()
	print("PASS Noli wiki guide in all settings languages")
	quit()
