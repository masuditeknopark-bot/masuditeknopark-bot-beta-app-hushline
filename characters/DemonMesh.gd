extends RefCounted

# Batch each independently animated part into a single opaque, vertex-coloured surface.
# The red edges and white strokes stay visible with the mobile renderer, without bloom.
const INK := Color("0f0516")
const WINE := Color("370423")
const RED := Color("d20625")
const FIRE := Color("ff2244")
const WHITE := Color("ffecde")
const GLYPHS := {
	"C": [[8,8,6,9,2,8,2,2,4,1,8,2]],
	"0": [[2,7,4,9,7,8,8,3,6,1,3,2,2,7],[3,3,7,7]],
	"L": [[3,9,2,1,8,2]],
	"K": [[2,9,2,1],[8,9,2,5,8,1]],
	"I": [[2,9,8,9],[5,9,5,1],[2,1,8,1]],
	"D": [[2,1,2,9,6,8,8,6,8,4,6,2,2,1]],
	"J": [[3,9,8,9,7,2,4,1,2,4]],
	"O": [[2,7,4,9,7,8,8,3,6,1,3,2,2,7]],
	"N": [[2,1,2,9,8,1,8,9]],
	"W": [[1,9,3,1,5,6,7,1,9,9]],
	"!": [[4,9,6,9,5,4,4,9],[5,2,5,1]],
	"eye": [[1,4,4,7,7,7,9,5,6,3,3,3,1,4],[5,7,5,3,6,5,5,7]],
	"grin": [[3,8,3,6],[7,8,7,6],[1,5,3,3,5,2,7,3,9,5]],
	"teeth": [[1,7,2,3,4,6,5,3,6,6,8,3,9,7],[1,4,5,2,9,4]],
	"cross": [[2,8,8,2],[8,8,2,2]],
	"@": [[8,2,4,1,1,4,2,7,5,9,8,7,8,4,5,4,4,6,6,6,5,3]],
}

var surface := SurfaceTool.new()

func _init():
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish() -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(mat)
	surface.index()
	return surface.commit()

func tri(a: Vector3, b: Vector3, c: Vector3, tint: Color):
	surface.set_normal((b-a).cross(c-a).normalized())
	surface.set_color(tint)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color):
	tri(a,b,c,tint)
	tri(a,c,d,tint)

# Chamfered armour plates with a bright ridge and dark, faceted sides.
func plate(p: Vector3, size: Vector3, tint := WINE, trim := RED):
	var h := size*.5
	var corner := minf(h.x,h.z)*.25
	var x := h.x-corner
	var z := h.z-corner
	var points := [Vector3(x,0,h.z),Vector3(h.x,0,z),Vector3(h.x,0,-z),Vector3(x,0,-h.z),
		Vector3(-x,0,-h.z),Vector3(-h.x,0,-z),Vector3(-h.x,0,z),Vector3(-x,0,h.z)]
	var lip := minf(.015,h.y*.3)
	for i in 8:
		var a: Vector3 = points[i]
		var b: Vector3 = points[(i+1)%8]
		var low := p-Vector3.UP*h.y
		var high := p+Vector3.UP*(h.y-lip)
		var top := p+Vector3.UP*h.y
		quad(low+a,low+b,high+b,high+a,trim.darkened(.38) if i%2==0 else tint.darkened(.28 if i==3 else 0))
		quad(high+a,high+b,top+b*.94,top+a*.94,trim)
		tri(top,top+a*.94,top+b*.94,tint.lerp(trim,.3))
		tri(low,low+b,low+a,INK)

# Segmented horns, claws and thorns have variable radius along their centreline.
func thorn(path: Array, radius: Array, hot := false):
	var last: Array[Vector3] = []
	for i in path.size():
		var axis: Vector3 = (path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var right := axis.cross(Vector3.BACK if absf(axis.z)<.9 else Vector3.UP).normalized()
		var ring: Array[Vector3] = []
		for j in 6:
			ring.append(path[i]+right.rotated(axis,TAU*j/6)*radius[i])
		if i>0:
			for j in 6:
				var k := (j+1)%6
				var color: Color = [RED,INK,WINE,RED,WINE,INK][j]
				if hot:
					color = [FIRE,WHITE,Color("ff8199"),RED,Color("ffb1be"),WHITE][j]
				if radius[i] == 0:
					tri(last[j],last[k],path[i],color)
				else:
					quad(last[j],last[k],ring[k],ring[j],color)
		last = ring

# Coordinates run from 0 to 10 with the origin in the lower-left corner.
func stroke(frame: Transform3D, points: Array, width: float, ink: Color, z: float):
	for i in range(2,points.size(),2):
		var a := Vector3(points[i-2],points[i-1],0)
		var b := Vector3(points[i],points[i+1],0)
		var v := (b-a).normalized()*width*.5
		var w := Vector3(-v.y,v.x,0)
		var bias := Vector3(-5,-5,z)
		quad(frame*(a-v*.6-w+bias),frame*(a-v*.6+w+bias),frame*(b+v*.6+w+bias),frame*(b+v*.6-w+bias),ink)

func panel(frame: Transform3D, half: float, z: float, color: Color):
	quad(frame*Vector3(-half,-half,z),frame*Vector3(half,-half,z),
		frame*Vector3(half,half,z),frame*Vector3(-half,half,z),color)

func tile(pos: Vector3, size: Vector2, symbol: String, rot := Vector3.ZERO, double_sided := false):
	var frame := Transform3D(Basis.from_euler(rot).scaled_local(Vector3(size.x*.1,size.y*.1,1)),pos)
	panel(frame,5,0,FIRE)
	for side in ([1,-1] if double_sided else [1]):
		panel(frame,4.6,.001*side,Color("800822"))
		panel(frame,4.1,.002*side,Color("23081d"))
		for path in GLYPHS[symbol]:
			stroke(frame,path,1.35,Color("b71035"),.003*side)
			stroke(frame,path,.62,WHITE,.004*side)
