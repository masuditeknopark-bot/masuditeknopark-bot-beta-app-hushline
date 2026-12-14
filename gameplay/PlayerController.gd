extends CharacterBody3D

var profile := preload("res://characters/survivors/dummy.tres")
var ability
var avatar
var pivot := Node3D.new()
var boom := SpringArm3D.new()
var camera := Camera3D.new()
var controls
var health
var collider := CollisionShape3D.new()
var capsule := CapsuleShape3D.new()

func _ready():
	floor_snap_length = .35
	if profile.has_meta("ability"):
		ability = load(profile.get_meta("ability")).new()
		add_child(ability)
		controls.cooldown = 0
	capsule.radius = .36
	capsule.height = 1.9
	collider.shape = capsule
	collider.position.y = .95
	add_child(collider)
	avatar = load(profile.get_meta("model")).new()
	add_child(avatar)
	avatar.dress(profile)
	avatar.rotation.y = PI
	add_child(pivot)
	pivot.position.y = 1.56
	pivot.rotation.x = -.22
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
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative)

func _physics_process(delta):
	var axis := Input.get_vector("left","right","forward","back")
	if controls.stick.length() > axis.length():
		axis = controls.stick
	var dir := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,pivot.rotation.y)
	var low: bool = controls.can_crouch and (controls.low or Input.is_key_pressed(KEY_CTRL))
	var fast: bool = controls.fast or Input.is_key_pressed(KEY_SHIFT)
	var speed: float = profile.get_meta("run" if fast else "walk")
	if low:
		speed = 1.85
	avatar.scale.y = move_toward(avatar.scale.y,.64 if low else 1.0,delta*3)
	capsule.height = avatar.scale.y*1.9
	collider.position.y = capsule.height*.5
	pivot.position.y = avatar.scale.y*1.56
	if ability:
		ability.step(delta)
		if controls.cast:
			ability.activate(self,dir)
			controls.cast = false
		if ability.dash_left > 0.00001:
			dir = ability.heading
			speed = profile.get_meta("dash_speed")
		controls.cooldown = ceili(ability.remaining)
	var motion := resolve_motion(dir,speed,delta)
	velocity.x = motion.x
	velocity.z = motion.z
	velocity.y -= 22*delta
	move_and_slide()
	if motion.length_squared() > .01:
		avatar.rotation.y = lerp_angle(avatar.rotation.y,atan2(motion.x,motion.z),minf(delta*15,1))
	avatar.animate(Vector2(velocity.x,velocity.z).length(),delta)

func resolve_motion(direction: Vector3, speed: float, _delta: float) -> Vector3:
	return direction*speed
