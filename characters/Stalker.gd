extends "res://characters/Traveler.gd"

# The supplied GLB has separate rigid pieces but no skeleton.
const MOUNT := Transform3D(Basis(Vector3.UP,PI)*.38,Vector3(.014,-.0135,-.12))
var elbows: Array[Node3D] = []
var knees: Array[Node3D] = []

func joint(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

func dress(_profile: Resource):
	torso_pivot = joint(self,Vector3.UP*.76)
	neck_pivot = joint(torso_pivot,Vector3(0,.68,.26))
	var mounts := {"Head":neck_pivot,"Uppertorso":torso_pivot,"Lowertorso":torso_pivot}
	for side in [-1,1]:
		var prefix := "Right" if side < 0 else "Left"
		var hip := joint(self,Vector3(.24*side,.75,0))
		var shoulder := joint(torso_pivot,Vector3(.53*side,.68,0))
		var knee := joint(hip,Vector3(.03*side,-.32,0))
		var elbow := joint(shoulder,Vector3(.11*side,-.36,0))
		limbs.append(hip)
		limbs.append(shoulder)
		knees.append(knee)
		elbows.append(elbow)
		mounts[prefix+"upperleg"] = hip
		mounts[prefix+"lowerleg"] = knee
		mounts[prefix+"upperarm"] = shoulder
		mounts[prefix+"lowerarm"] = elbow
	var model := preload("res://assets/stalker/stalker.glb").instantiate()
	for part in model.find_children("*","MeshInstance3D",true,false):
		var material: StandardMaterial3D = part.mesh.surface_get_material(0)
		var key := material.resource_name.trim_suffix("1Mtl")
		if not mounts.has(key): continue # Exclude the presentation backdrop.
		var parent: Node3D = mounts[key]
		var transforms := preload("res://characters/MilestoneModel.gd")
		var rest := MOUNT*transforms.relative_transform(part,model)
		part.owner = null
		part.reparent(parent,false)
		part.transform = transforms.relative_transform(parent,self).affine_inverse()*rest
		part.material_override = material.duplicate()
	model.free()

func animate(speed: float,delta: float):
	super.animate(speed,delta)
	for i in 2:
		var step := cos(phase)*(1 if i==0 else -1)
		knees[i].rotation.x = maxf(0,-step)*gait_mix*.48
		elbows[i].rotation.x = -.08-.22*gait_mix
		limbs[2*i+1].rotation.x *= .72

func pose_attack(progress: float):
	for i in 2:
		limbs[2*i+1].rotation.x -= strike_weight(progress)*1.42
