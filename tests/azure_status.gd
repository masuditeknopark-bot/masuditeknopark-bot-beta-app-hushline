extends SceneTree

var failures := 0

func _initialize():
	run.call_deferred()

func check(value: bool, message: String):
	if value:
		print("PASS ",message)
	else:
		failures += 1
		push_error(message)

func run():
	var status = preload("res://systems/FighterStatus.gd").new()
	var health = preload("res://systems/HealthSystem.gd").new()
	root.add_child(status)
	root.add_child(health)
	status.add_atropa(2,30)
	status._physics_process(29)
	status.add_atropa(1,30)
	status._physics_process(2)
	check(status.atropa.size()==1,"Atropa stacks expire independently")
	check(status.consume_atropa()==1 and status.atropa.is_empty(),"consumption returns and removes active stacks")
	health.invulnerable_left = .5
	health.damage(25)
	check(health.current==100,"invulnerability prevents damage")
	health._physics_process(.5)
	health.damage(25)
	check(health.current==75,"damage resumes when invulnerability expires")
	quit(failures)
