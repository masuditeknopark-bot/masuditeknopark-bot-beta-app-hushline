extends RefCounted

const PROFILES: Array[Resource] = [
	preload("res://characters/survivors/dummy.tres"),
	preload("res://characters/killers/bara.tres"),
	preload("res://characters/killers/four_dimensional.tres"),
	preload("res://characters/survivors/swordmaster.tres"),
	preload("res://characters/survivors/caretaker.tres"),
	preload("res://characters/killers/azure.tres"),
	preload("res://characters/killers/rochas.tres"),
	preload("res://characters/killers/flower.tres"),
	preload("res://characters/survivors/007n7.tres"),
	preload("res://characters/survivors/deivy.tres"),
	preload("res://characters/killers/noli.tres"),
	preload("res://characters/killers/stalker.tres"),
]

const SURVIVORS := [0,3,4,8,9]
const KILLERS := [1,2,5,6,7,10,11]

static func is_killer(index: int) -> bool:
	return PROFILES[index].has_meta("controller")
