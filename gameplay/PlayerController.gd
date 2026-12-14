extends CharacterBody3D

const OUTLINE := preload("res://assets/reveal.gdshader")
var condition := preload("res://systems/FighterStatus.gd").new()
var health := preload("res://systems/HealthSystem.gd").new()
var local_input := true
var alive := true
var stamina := preload("res://systems/Stamina.gd").new()
var reveal_left := 0.0
var show_reveals := true
var outline := ShaderMaterial.new()
var meshes: Array[Node]

var profile := preload("res://characters/survivors/dummy.tres")
var ability
var avatar
var pivot := Node3D.new()
var boom: SpringArm3D
var camera: Camera3D
var controls
var collider := CollisionShape3D.new()
var capsule := CapsuleShape3D.new()

func _ready():
	floor_snap_length = .35
	add_child(condition)
	add_child(health)
	if local_input:
		condition.glitch.connect(controls.play_glitch)
	if profile.has_meta("ability"):
		ability = load(profile.get_meta("ability")).new()
		add_child(ability)
		controls.cooldown = 0
		controls.ghost_cooldown = 0
		controls.configure_survivor(profile.get_meta("survivor_labels",PackedStringArray()))
	capsule.radius = .36
	capsule.height = 1.9
	collider.shape = capsule
	collider.position.y = .95
	add_child(collider)
	avatar = load(profile.get_meta("model")).new()
	add_child(avatar)
	avatar.dress(profile)
	avatar.rotation.y = PI
	outline.shader = OUTLINE
	meshes = avatar.find_children("*","MeshInstance3D",true,false)
	add_child(pivot)
	pivot.position.y = 1.56
	pivot.rotation.x = -.22
	if local_input:
		boom = SpringArm3D.new()
		camera = Camera3D.new()
		pivot.add_child(boom)
		boom.spring_length = 3.5
		boom.margin = .15
		boom.add_excluded_object(get_rid())
		boom.add_child(camera)
		camera.current = true

func look(relative: Vector2):
	pivot.rotation.y -= relative.x*.005
	pivot.rotation.x = clampf(pivot.rotation.x-relative.y*.005,-1.1,.32)

func _unhandled_input(event):
	if local_input and alive and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative)

func _physics_process(delta):
	if not alive:
		return
	var axis: Vector2 = controls.stick
	if local_input:
		axis = controls.movement()
	var dir := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,pivot.rotation.y)
	var low: bool = controls.can_crouch and (controls.low or (local_input and Input.is_key_pressed(KEY_CTRL)))
	var fast: bool = controls.fast or (local_input and Input.is_key_pressed(KEY_SHIFT))
	var stunned := condition.is_stunned()
	if ability:
		ability.step(delta)
		ability.step_cola(self,delta)
		if stunned:
			ability.cancel()
	var boosted: bool = ability != null and ability.boost_left > .00001
	var drinking: bool = ability != null and ability.drinking > .00001
	fast = stamina.step(delta,fast and not low and not stunned and not drinking and axis.length_squared()>.01,boosted)
	var speed: float = profile.get_meta("run" if fast else "walk")
	if low:
		speed = 1.85
	avatar.scale.y = move_toward(avatar.scale.y,.64 if low else 1.0,delta*3)
	capsule.height = avatar.scale.y*1.9
	collider.position.y = capsule.height*.5
	pivot.position.y = avatar.scale.y*1.56
	if reveal_left > 0:
		reveal_left = maxf(0,reveal_left-delta)
		if reveal_left <= .00001:
			set_highlight(false)
	if ability:
		if controls.cast and not stunned:
			ability.activate(self,dir)
			controls.cast = false
		if ability.dash_left > 0.00001:
			dir = ability.heading
			speed = profile.get_meta("dash_speed")
		if controls.ghostcast and not stunned:
			ability.activate_ghost(self)
			controls.ghostcast = false
		if controls.colacast and not stunned and profile.has_meta("cola_duration"):
			ability.start_cola(self)
		controls.cast = false
		controls.ghostcast = false
		controls.colacast = false
		controls.cola_cooldown = ceili(ability.cola_remaining)
		controls.cooldown = ceili(ability.remaining)
		controls.ghost_cooldown = ceili(ability.ghost_remaining)
		avatar.visible = not condition.is_invisible()
	if boosted:
		speed *= float(profile.get_meta("cola_speed"))
	if drinking:
		speed *= .5
	var motion := resolve_motion(dir,speed,delta)*condition.speed_factor()
	if stunned:
		motion = Vector3.ZERO
	var before := global_position
	if local_input:
		boom.position.x = move_toward(boom.position.x,.65 if controls.shiftlock else 0.0,delta*6.0)
	velocity.x = motion.x
	velocity.z = motion.z
	velocity.y -= 22*delta
	move_and_slide()
	if ability:
		ability.after_move(self,before)
	if controls.shiftlock and not stunned:
		avatar.rotation.y = pivot.rotation.y+PI
	elif motion.length_squared() > .01:
		avatar.rotation.y = lerp_angle(avatar.rotation.y,atan2(motion.x,motion.z),minf(delta*15,1))
	avatar.animate(Vector2(velocity.x,velocity.z).length(),delta)
	if ability and ability.has_method("attack_pose"):
		avatar.pose_attack(ability.attack_pose())

func resolve_motion(direction: Vector3, speed: float, _delta: float) -> Vector3:
	return direction*speed

func reveal(seconds: float):
	if alive:
		reveal_left = seconds
		set_highlight(true)

func set_highlight(enabled: bool):
	for mesh in meshes:
		mesh.material_overlay = outline if enabled and show_reveals else null

func eliminate():
	alive = false
	collision_layer = 0
	avatar.hide()
	remove_from_group("survivor_target")
	set_physics_process(false)
