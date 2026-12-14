extends RefCounted

const PROFILES: Array[Resource] = [
	preload("res://characters/survivors/dummy.tres"),
	preload("res://characters/killers/bara.tres"),
	preload("res://characters/killers/four_dimensional.tres"),
	preload("res://characters/survivors/swordmaster.tres"),
]

static func is_killer(index: int) -> bool:
	return PROFILES[index].has_meta("controller")
