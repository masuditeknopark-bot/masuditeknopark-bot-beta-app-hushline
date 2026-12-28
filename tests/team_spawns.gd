extends SceneTree

func _initialize():
	var positions := {}
	for round_index in 1000:
		var starts := preload("res://maps/TeamSpawns.gd").new()
		positions[starts.killers[0]] = true
		for team in [starts.killers,starts.survivors]:
			assert(team.size() >= 9)
			for i in team.size():
				for j in i:
					assert(team[i].distance_to(team[j]) >= 8)
		for killer in starts.killers:
			for survivor in starts.survivors:
				assert(killer.distance_to(survivor) >= 96)
	assert(positions.size() > 1)
	print("PASS 1000 rounds, unique killer starts: ",positions.size())
	quit()
