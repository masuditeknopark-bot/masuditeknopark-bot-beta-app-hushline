extends SceneTree

func _initialize():
	var condition = preload("res://systems/FighterStatus.gd").new()
	assert(condition.stun(1.0))
	assert(not condition.stun(4.0) and condition.stun_left==1.0)
	condition._physics_process(1.0)
	assert(not condition.is_stunned() and not condition.stun(1.0))
	condition._physics_process(6.6)
	assert(not condition.stun(1.0))
	condition._physics_process(.1)
	assert(condition.stun(1.0))
	condition.free()
	print("PASS stun cannot chain, expires cleanly, and can be reapplied after 6.7 seconds")
	quit()
