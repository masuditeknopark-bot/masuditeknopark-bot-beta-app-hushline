extends CharacterBody3D

const PROFILE := preload("res://characters/survivors/dummy.tres")
const OUTLINE := preload("res://assets/reveal.gdshader")
var health := preload("res://systems/HealthSystem.gd").new()
var avatar
var badge := Label3D.new()
var reveal_left := 0.0
var patrol := PackedVector3Array()
var next_stop := 0
var silhouette := ShaderMaterial.new()
var meshes: Array[Node]

func _ready():
	collision_layer = 2
	collision_mask = 1
	var capsule := CapsuleShape3D.new()
	capsule.radius = .32
	capsule.height = 1.85
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = .925
	add_child(collider)
	avatar = load(PROFILE.get_meta("model")).new()
	add_child(avatar)
	avatar.dress(PROFILE)
	meshes = avatar.find_children("*","MeshInstance3D",true,false)
	silhouette.shader = OUTLINE
	add_child(health)
	add_to_group("survivor_target")
	health.changed.connect(update_badge)
	health.depleted.connect(eliminate)
	badge.position.y = 2.24
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.pixel_size = .006
	badge.font_size = 40
	add_child(badge)
	update_badge()

func update_badge():
	var burn := "  •  TERBAKAR" if health.burn_ticks > 0 else ""
	badge.text = "Dummy   %d/%d%s" % [health.current,health.maximum,burn]
	badge.modulate = Color("ffb461") if not burn.is_empty() else Color("f2e8dc")

func reveal(seconds: float):
	if health.current <= 0:
		return
	reveal_left = seconds
	set_highlight(true)

func set_highlight(active: bool):
	badge.no_depth_test = active
	for mesh in meshes:
		mesh.material_overlay = silhouette if active else null

func eliminate():
	remove_from_group("survivor_target")
	set_highlight(false)
	collision_layer = 0
	avatar.hide()
	badge.hide()
	set_physics_process(false)

func _physics_process(delta: float):
	if reveal_left > 0:
		reveal_left = maxf(0,reveal_left-delta)
		if reveal_left <= .00001:
			reveal_left = 0
			set_highlight(false)
	var direction := Vector3.ZERO
	if not patrol.is_empty():
		var offset := patrol[next_stop]-position
		offset.y = 0
		if offset.length() < .2:
			next_stop = (next_stop+1)%patrol.size()
		else:
			direction = offset.normalized()
			avatar.rotation.y = atan2(direction.x,direction.z)
	velocity.x = direction.x*2.2
	velocity.z = direction.z*2.2
	velocity.y -= 22*delta
	move_and_slide()
	avatar.animate(Vector2(velocity.x,velocity.z).length(),delta)
