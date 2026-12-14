extends CharacterBody3D

const PROFILE := preload("res://characters/survivors/dummy.tres")
const OUTLINE := preload("res://assets/reveal.gdshader")
var condition := preload("res://systems/FighterStatus.gd").new()
var brain := preload("res://gameplay/SurvivorBrain.gd").new()
var ai_enabled := true
var stamina := preload("res://systems/Stamina.gd").new()
var health := preload("res://systems/HealthSystem.gd").new()
var avatar
var badge := Label3D.new()
var reveal_left := 0.0
var show_reveals := true
var silhouette := ShaderMaterial.new()
var meshes: Array[Node]

func _ready():
	floor_snap_length = .35
	add_child(condition)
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
	badge.no_depth_test = active and show_reveals
	for mesh in meshes:
		mesh.material_overlay = silhouette if active and show_reveals else null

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
	var direction := brain.steer(self,delta) if ai_enabled else Vector3.ZERO
	var running := stamina.step(delta,brain.running and not direction.is_zero_approx(),false)
	var pace := (5.35 if running else 2.05)*condition.speed_factor()
	if not direction.is_zero_approx():
		avatar.rotation.y = atan2(direction.x,direction.z)
	velocity.x = direction.x*pace
	velocity.z = direction.z*pace
	velocity.y -= 22*delta
	move_and_slide()
	avatar.animate(Vector2(velocity.x,velocity.z).length(),delta)
