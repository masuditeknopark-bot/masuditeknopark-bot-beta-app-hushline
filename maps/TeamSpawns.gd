extends RefCounted

var killers: Array[Vector3] = []
var survivors: Array[Vector3] = []

func _init():
	var side := 1 if randf() < .5 else -1
	killers = lane(side)
	survivors = lane(-side)

# Shared lanes clear of obstacles on both Glass House layouts.
static func lane(side: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var outer := [-56,-44,-36,-28,-20,-12,0,16] if side < 0 else [-44,-36,-28,-20,-12,0,8,16]
	var inner := [-44,-36,-28,-8,0,8] if side < 0 else [-44,-36,-8,0,8]
	for x in outer:
		points.append(Vector3(x,.05,56*side))
	for x in inner:
		points.append(Vector3(x,.05,48*side))
	points.shuffle()
	return points
