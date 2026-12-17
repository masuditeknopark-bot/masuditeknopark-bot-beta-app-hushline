extends "res://gameplay/PlayerController.gd"

const Roster := preload("res://characters/Roster.gd")
const RemoteInput := preload("res://multiplayer/RemoteInput.gd")

var brain := preload("res://gameplay/SurvivorBrain.gd").new()
var badge := Label3D.new()
var ai_enabled := true:
	set(value):
		ai_enabled = value
		if not value and is_node_ready():
			controls.stick = Vector2.ZERO
			controls.fast = false
			controls.shiftlock = false
			ability.cancel()

func _init():
	profile = Roster.PROFILES[Roster.SURVIVORS.pick_random()]
	local_input = false
	controls = RemoteInput.new()

func _ready():
	collision_layer = 2
	collision_mask = 1
	super._ready()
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
	badge.text = "%s   %d/%d%s" % [profile.resource_name,health.current,health.maximum,burn]
	badge.modulate = Color("ffb461") if not burn.is_empty() else Color("f2e8dc")

func set_highlight(active: bool):
	super.set_highlight(active)
	badge.no_depth_test = active and show_reveals

func eliminate():
	super.eliminate()
	set_highlight(false)
	badge.hide()

func _physics_process(delta: float):
	if ai_enabled and alive:
		# The AI supplies inputs. Movement, stamina and all casts still run through PlayerController.
		var direction := brain.steer(self,delta)
		direction = direction.rotated(Vector3.UP,-pivot.rotation.y)
		controls.stick = Vector2(direction.x,direction.z)
		controls.fast = brain.running
	super._physics_process(delta)
	badge.visible = alive and not condition.is_invisible() and (not "trick_left" in ability or ability.trick_left <= 0)
