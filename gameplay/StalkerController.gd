extends "res://gameplay/KillerController.gd"

var strikes := 0
var chain := 0.0
var exposed := 0.0
var cloak := .85
var night := 0.0
var pulse := 0.0
var attached := false
var landing := false
var stone: MeshInstance3D

func survivors() -> Array:
	return get_tree().get_nodes_in_group("survivor_target").filter(func(t): return t.health.current > 0)

func _physics_process(delta):
	chain = maxf(0,chain-delta)
	if chain == 0: strikes = 0
	exposed = maxf(0,exposed-delta)
	night = maxf(0,night-delta)
	pulse -= delta
	var near := false
	for t in survivors():
		if global_position.distance_to(t.global_position)<10.64: near = true
		if night > 0 and pulse <= 0: t.reveal(.55)
	if night > 0 and pulse <= 0: pulse = 1.5
	cloak = 0.0 if exposed>0 else move_toward(cloak,0.0 if near else .85,delta*.85/(3 if near else 4))
	for mesh in meshes:
		var mat := mesh.material_override as StandardMaterial3D
		if mat:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if cloak>0 else BaseMaterial3D.TRANSPARENCY_DISABLED
			mat.albedo_color.a = 1.0-cloak
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if cloak>.5 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if condition.is_stunned():
		attached = false
		landing = false
	super._physics_process(delta)
	if landing and is_on_floor():
		landing = false
		for t in survivors():
			if global_position.distance_to(t.global_position)<=3.08 and Combat.clear_path(get_world_3d(),global_position,t.global_position):
				t.health.damage(15,true)
				t.condition.stun(.75)
		health.invulnerable_left = 1.0

func resolve_motion(direction: Vector3,speed: float,delta: float) -> Vector3:
	var motion := super.resolve_motion(direction,speed,delta)
	if attached:
		velocity.y = 22*delta
		return Vector3.ZERO
	return motion

func cast_skill(slot: int):
	if attached and slot not in [0,2,3]: return
	if attached and slot in [0,2] and casting < 0:
		attached = false
		landing = slot == 0
		velocity.y = -10
		return
	super.cast_skill(slot)

func aim_hit(distance: float,mask: int) -> Dictionary:
	var origin := pivot.global_position
	var ray := PhysicsRayQueryParameters3D.create(origin,origin-pivot.global_basis.z*distance,mask,[get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray)

func perform_skill(slot: int,forward: Vector3) -> bool:
	if slot in [0,1,4]: exposed = 2
	match slot:
		0,1:
			swing_heading = forward
			swing_left = SWING_RECOVERY
			var connected := false
			if slot == 1: condition.slow_for(1,.2)
			for t in survivors():
				var diff: Vector3 = t.global_position-global_position
				if diff.length() > (2.1 if slot==0 else 4.2) or diff.normalized().dot(forward)<.4: continue
				if not Combat.clear_path(get_world_3d(),global_position,t.global_position): continue
				if slot == 0:
					# Count one combo step per successful swing, even in a crowd.
					if not connected:
						connected = true
						strikes = (strikes+1)%3
						chain = 3
						if strikes == 0: timers[0] = maxf(timers[0],2)
					t.health.damage(18 if strikes==0 else 6,true)
					if strikes == 0:
						t.move_and_collide(forward*.9)
						t.condition.haste_left = 1
				else:
					var close := diff.length()<=2.1
					t.health.damage(25 if close else 10,true)
					t.condition.helpless_left = maxf(t.condition.helpless_left,5 if close else 3)
					if close: t.condition.glitch.emit(.6,.65)
		2:
			var wall := aim_hit(16,1)
			if wall.is_empty() or wall.normal.y>.4:
				timers[2] = 5
				return false
			var point: Vector3 = wall.position+wall.normal*.45-Vector3.UP*(1.07 if wall.normal.y<-.7 else .95)
			move_and_collide(point-global_position)
			attached = global_position.distance_to(point)<.25
			if not attached: timers[2] = 5
		3:
			if not stone:
				stone = MeshInstance3D.new()
				stone.mesh = SphereMesh.new()
				add_child(stone)
				stone.position = Vector3(0,2.45,0)
				timers[3] = .35
			else:
				var hit := aim_hit(73.5 if night>0 else 42,3)
				var end: Vector3 = hit.get("position",pivot.global_position-pivot.global_basis.z*(73.5 if night>0 else 42))
				if not hit.is_empty(): end += hit.normal*.02
				var rock := stone
				stone = null
				rock.top_level = true
				var flight := create_tween()
				flight.tween_property(rock,"global_position",end,rock.global_position.distance_to(end)/49).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				flight.tween_callback(func():
					for t in survivors():
						if end.distance_to(t.collider.global_position)<=3.78 and Combat.clear_ray(get_world_3d(),end,t.collider.global_position):
							t.health.damage(20,true)
					rock.queue_free())
		4:
			night = 12
			pulse = 0
			for t in survivors(): t.condition.darkness_left = maxf(t.condition.darkness_left,night)
	return true

func stalker_bot(distance: float,seen: bool) -> int:
	if timers[4]<=0 and distance<16: return 4
	if not seen: return -1
	if distance<=4.2 and timers[1]<=0: return 1
	if distance<=2.1: return 0
	return 3 if timers[3]<=0 else -1
