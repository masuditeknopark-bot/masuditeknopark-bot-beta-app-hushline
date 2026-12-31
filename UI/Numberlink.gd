extends RefCounted

const COLORS := [Color("64e0be"),Color("ffa85a"),Color("ab9bff"),Color("ff7897"),Color("6bcaff"),Color("ffdf65")]
# Endpoints of disjoint paths on a 7 x 7 board. Rotations and reflections
# preserve a valid solution, including when a pair is omitted.
const BOARDS := [
	[0,23, 1,12, 6,48, 17,29, 21,46, 8,10],
	[2,28, 3,20, 8,32, 9,26, 27,43, 23,25],
	[14,6, 8,24, 11,34, 21,38, 35,48, 15,22]]
const CELL := 44.
const ORIGIN := Vector2(-132,-116)
var blobs := false
var dots: Array[Vector2] = []
var paths: Array[PackedVector2Array] = []
var current := -1
var goal: Vector2

func reset(freehand: bool, level: int):
	blobs = freehand
	dots.clear()
	paths.clear()
	current = -1
	var board: Array = BOARDS.pick_random()
	var rotation := randi_range(0,3)*PI*.5
	var flip := -1 if randf() < .5 else 1
	for i in mini(6,3+level)*2:
		var cell: int = board[i]
		var v := Vector2((cell%7-3)*flip,floori(cell/7.)-3).rotated(rotation).round()
		var p := ORIGIN+(v+Vector2(3,3))*CELL
		if blobs: p += Vector2.from_angle(randf()*TAU)*5
		dots.append(p)
		if i%2 == 0: paths.append(PackedVector2Array())

func start(p: Vector2):
	for i in dots.size():
		if p.distance_to(dots[i]) <= 22:
			current = i >> 1
			goal = dots[i^1]
			paths[current] = PackedVector2Array([dots[i]])
			return

func drag(p: Vector2) -> bool:
	if current < 0: return false
	var path := paths[current]
	var last := path[-1]
	if blobs:
		if not Rect2(ORIGIN-Vector2(22,22),Vector2(308,308)).has_point(p): return false
		if p.distance_to(goal) < 21: p = goal
		if last.distance_to(p) < 4 and p != goal: return false
		for dot in dots:
			if dot != goal and dot != path[0] and Geometry2D.get_closest_point_to_segment(dot,last,p).distance_to(dot) < 18:
				return false
		for other in paths:
			for k in range(1,other.size()):
				if other == path and k == path.size()-1: continue
				if Geometry2D.segment_intersects_segment(last,p,other[k-1],other[k]) != null: return false
		path.append(p)
	else:
		var cell := ((p-ORIGIN)/CELL).round()
		if cell.x < 0 or cell.y < 0 or cell.x > 6 or cell.y > 6: return false
		p = ORIGIN+cell*CELL
		if p.x != last.x and p.y != last.y: return false
		while last != p:
			last += (p-last).sign()*CELL
			if path.size() > 1 and last == path[-2]:
				path.resize(path.size()-1)
				continue
			if last != goal and dots.has(last): return false
			for other in paths:
				if other.has(last): return false
			path.append(last)
			if last == goal: break
	if path[-1] != goal: return false
	current = -1
	return paths.all(func(line): return not line.is_empty())

func release():
	if current >= 0: paths[current].clear()
	current = -1

func paint(canvas: Control):
	if not blobs:
		for i in 8:
			var pos := ORIGIN-Vector2(22,22)
			canvas.draw_line(pos+Vector2(i*CELL,0),pos+Vector2(i*CELL,308),Color("48637a"),1.5)
			canvas.draw_line(pos+Vector2(0,i*CELL),pos+Vector2(308,i*CELL),Color("48637a"),1.5)
	for i in paths.size():
		if paths[i].size() > 1: canvas.draw_polyline(paths[i],COLORS[i],8.,true)
	for i in dots.size():
		var n := i >> 1
		canvas.draw_circle(dots[i],18,COLORS[n],true,-1,true)
		canvas.draw_string(ThemeDB.fallback_font,dots[i]+Vector2(-17,7),str(n+1),HORIZONTAL_ALIGNMENT_CENTER,34,20,Color("081621"))
