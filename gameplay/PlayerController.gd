extends CharacterBody3D

signal points_earned(amount: int)

const OUTLINE := preload("res://assets/reveal.gdshader")
const View := preload("res://systems/FighterView.gd")
var highlighted := false
var translucent := false
var condition := preload("res://systems/FighterStatus.gd").new()
var health := preload("res://systems/HealthSystem.gd").new()
var local_input := true
var alive := true
var stamina := preload("res://systems/Stamina.gd").new()
var reveal_left := 0.0
var show_reveals := true
var outline := ShaderMaterial.new()
var meshes: Array[Node]

var pose_elapsed := 0.0
var view_factor := 1.0
var profile := preload("res://characters/survivors/dummy.tres")
var ability
var skills_disabled := false
var juggernaut := false
var punch_left := 0.0
const PUNCH_COOLDOWN := 2.0
var avatar
var pivot := Node3D.new()
var boom: SpringArm3D
var camera: Camera3D
var fighter_bars: Node3D
var controls
var collider := CollisionShape3D.new()
var capsule := CapsuleShape3D.new()

func _ready():
	floor_snap_length = .35
	health.maximum = int(profile.get_meta("hp",100))
	health.current = health.maximum
	stamina.maximum = float(profile.get_meta("stamina",100))
	stamina.current = stamina.maximum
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
	var bars := preload("res://UI/FighterBars.gd").new()
	bars.actor = self
	add_child(bars)
	fighter_bars = bars
	var height := float(profile.get_meta("visual_height",1.9))
	bars.position.y = height + .45
	view_factor = height / 1.9
	avatar.rotation.y = PI
	outline.shader = OUTLINE
	meshes = avatar.find_children("*","MeshInstance3D",true,false)
	add_child(pivot)
	pivot.position.y = 1.56 * view_factor
	pivot.rotation.x = -.22
	if local_input:
		boom = SpringArm3D.new()
		camera = Camera3D.new()
		pivot.add_child(boom)
		boom.spring_length = 3.5 * view_factor
		boom.margin = .15
		boom.collision_mask = 1
		boom.add_excluded_object(get_rid())
		boom.add_child(camera)
		camera.current = true
	reset_physics_interpolation()

func look(relative: Vector2):
	relative *= float(preload("res://systems/GameSettings.gd").value("sensitivity"))
	pivot.rotation.y -= relative.x*.005
	pivot.rotation.x = clampf(pivot.rotation.x-relative.y*.005,-1.1,.32)

func _unhandled_input(event):
	if local_input and alive and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative)

func _physics_process(delta):
	if not alive:
		return
	var axis: Vector2 = controls.stick
	if local_input:
		axis = controls.movement()
	var dir := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,pivot.rotation.y)
	var low: bool = controls.crouch_pressed() if local_input else controls.can_crouch and controls.low
	var fast: bool = controls.sprint_pressed() if local_input else controls.fast
	var stunned := condition.is_stunned()
	if ability:
		var requests := [controls.cast,controls.ghostcast,controls.colacast,controls.fourthcast]
		controls.cast = false
		controls.ghostcast = false
		controls.colacast = false
		controls.fourthcast = false
		if stunned:
			ability.cancel()
		ability.step(self,delta)
		if not alive or health.current == 0:
			return
		if not stunned:
			for slot in requests.size():
				if requests[slot] and not skills_disabled and condition.helpless_left <= 0:
					ability.request(self,slot)
		if local_input:
			View.survivor_cooldowns(controls,ability.cooldowns())
		if translucent != condition.is_invisible():
			translucent = condition.is_invisible()
			View.ghost(meshes,translucent,profile.resource_name == "Noob" and avatar.get("default_skin") == true)
	if juggernaut:
		step_punch(delta,stunned)
	if ability and ability.get("spirit")!=null:
		ability.fly(self,dir,fast,low,delta)
		dir = Vector3.ZERO
		low = false
		fast = false
	var boosted: bool = ability != null and ability.boost_left > .00001
	fast = stamina.step(delta,fast and not low and not stunned and axis.length_squared()>.01,boosted)
	var speed: float = profile.get_meta("run" if fast else "walk")
	if low:
		speed = 1.85
	avatar.scale.y = move_toward(avatar.scale.y,.64 if low else 1.0,delta*3)
	capsule.height = avatar.scale.y*1.9
	collider.position.y = capsule.height*.5
	if not ability or ability.get("spirit")==null:
		pivot.position.y = avatar.scale.y*1.56*view_factor
	if reveal_left > 0:
		reveal_left = maxf(0,reveal_left-delta)
		if reveal_left <= .00001:
			set_highlight(false)
	if boosted:
		speed = minf(speed,float(profile.get_meta("walk")))*float(profile.get_meta("cola_speed"))
	if ability and ability.hearing:
		speed *= .2
	var motion := resolve_motion(dir,speed,delta)*condition.speed_factor()
	if ability and ability.get("stab_moved") == true:
		motion = Vector3.ZERO
	var skill = ability if ability else self
	if (ability or has_method("cast_skill")) and skill.windup_left > 0:
		motion /= 1.5
	if stunned:
		motion = Vector3.ZERO
	if local_input:
		boom.position.x = move_toward(boom.position.x,.65 if controls.shiftlock else 0.0,delta*6.0)
	velocity.x = motion.x
	velocity.z = motion.z
	velocity.y -= 22*delta
	move_and_slide()
	var pose: float = ability.attack_pose() if ability and ability.has_method("attack_pose") else 1.0
	var aiming := pose >= 2.0 and pose <= 3.0
	if (controls.shiftlock or aiming) and not stunned:
		avatar.rotation.y = pivot.rotation.y+PI
	elif motion.length_squared() > .01:
		avatar.rotation.y = lerp_angle(avatar.rotation.y,atan2(motion.x,motion.z),minf(delta*15,1))
	pose_elapsed += delta
	if not local_input and not stunned and pose == 1.0:
		var camera := get_viewport().get_camera_3d()
		if camera:
			var distance_sq := camera.global_position.distance_squared_to(global_position)
			var interval := .1 if distance_sq > 6400 else (.05 if distance_sq > 1600 else 0.0)
			if pose_elapsed < interval:
				return
	avatar.animate(Vector2(velocity.x,velocity.z).length(),pose_elapsed)
	avatar.animate_stun(condition.stun_left > 0,pose_elapsed)
	pose_elapsed = 0.0
	if ability and avatar.has_method("pose_attack"):
		avatar.pose_attack(pose)

	if juggernaut and punch_left > PUNCH_COOLDOWN-.28 and not stunned:
		var progress := (PUNCH_COOLDOWN-punch_left)/.28
		avatar.limbs[3].rotation.x -= 1.6*sin(progress*PI)

func step_punch(delta: float, stunned: bool):
	punch_left = maxf(0.0,punch_left-delta)
	var requested: bool = controls.punch_requested if local_input else true
	if local_input:
		controls.punch_requested = false
	if requested and punch_left <= .00001 and not stunned and not skills_disabled and ability.casting < 0 and ability.get("spirit") == null:
		var facing: Vector3 = -pivot.global_basis.z if controls.shiftlock else avatar.global_basis.z
		var target = preload("res://systems/CombatSystem.gd").melee_target(self,facing.slide(Vector3.UP).normalized(),2.0,"killer_target")
		if local_input or target:
			punch_left = PUNCH_COOLDOWN
		if target:
			target.health.damage(20)
	if local_input and controls.punch_seconds != ceili(punch_left):
		controls.punch_seconds = ceili(punch_left)
		controls.queue_redraw()

func resolve_motion(direction: Vector3, speed: float, _delta: float) -> Vector3:
	return direction*speed

func reveal(seconds: float):
	if alive:
		reveal_left = maxf(reveal_left,seconds)
		if show_reveals:
			set_highlight(true)

func set_highlight(enabled: bool):
	highlighted = enabled
	for mesh in meshes:
		mesh.material_overlay = outline if enabled else null

func eliminate():
	alive = false
	if ability:
		ability.cancel()
	set_highlight(false)
	collision_layer = 0
	avatar.hide()
	remove_from_group("survivor_target")
	set_physics_process(false)
