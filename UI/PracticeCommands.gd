extends "res://UI/PracticeMenu.gd"

const Roster := preload("res://characters/Roster.gd")
var arena
var killer_player := false
var killer_index := 0
var role_index := 0
var frozen := false
var unlimited := false
var invincible := false
var summary: Label
var role_button: Button
var killer_button: Button
var toggle: Button
var cooldown: Button
var protection: Button
var launcher: Button
var time_button: Button
var time_frozen := true
var prior_time := 0.0

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	arena = get_parent()
	killer_player = arena.profile.has_meta("controller")
	arena.round_state.clock_changed.connect(arena.survival_hud.show_clock)
	super._ready()
	show()
	set_open(false)

func build_options():
	title("COMMAND PANEL")
	summary = title("")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	panel.add_child(grid)
	role_button = option("",cycle_role,false,grid)
	option("+ Survivor Bot",spawn,true,grid)
	toggle = option("",freeze,false,grid)
	killer_button = option("",replace_killer,true,grid)
	option("Next Killer",next_killer,false,grid).disabled = killer_player
	option("Remove Killer",remove_killer,false,grid).disabled = killer_player
	option("Kill Nearest Bot",kill_nearest,false,grid)
	option("Kill All Survivors",kill_all,false,grid)
	option("Clear Bots",clear_bots,false,grid)
	option("Reset Cooldowns",reset_cooldowns,false,grid)
	cooldown = option("",toggle_cooldown,false,grid)
	protection = option("",toggle_protection,false,grid)
	option("Restore HP + Stamina",restore,false,grid)
	option("Exit Practice",arena.round_state.finish,false,grid)
	option("Resume",set_open.bind(false),true,grid)
	time_button = option("",toggle_time,true)
	launcher = option("Commands",set_open.bind(true),true,overlay)
	launcher.reparent(self)
	launcher.position = Vector2(28,98)
	launcher.custom_minimum_size = Vector2(185,52)
	launcher.reset_size()

func set_open(open: bool):
	arena.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
	overlay.visible = open
	launcher.visible = not open
	sync_time()
	if open:
		arena.hud.stick = Vector2.ZERO
		arena.hud.fast = false
		arena.hud.fingers.clear()
		refresh()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open or DisplayServer.is_touchscreen_available() else Input.MOUSE_MODE_CAPTURED

func toggle_time():
	time_frozen = not time_frozen
	sync_time()

func sync_time():
	var state = arena.round_state
	if not is_instance_valid(state) or state.ended:
		return
	var paused := time_frozen or overlay.visible
	state.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	time_button.text = "Time Freeze   ON" if time_frozen else "Time Freeze   OFF"
	update_lms()
	arena.survival_hud.show_clock(ceili(state.time_left))
	if time_frozen:
		arena.survival_hud.timer.text += "  •  FROZEN"
	arena.terror.stream_paused = paused and state.last_survivor

func update_lms():
	var state = arena.round_state
	if not is_instance_valid(state) or state.ended or overlay.visible:
		return
	var has_killer := killer_player or is_instance_valid(arena.hunter)
	var duel: bool = has_killer and arena.remaining_targets == 1
	if state.last_survivor and not duel:
		state.last_survivor = false
		state.lms_reveal_left = 0.0
		state.time_left = prior_time
		arena.terror.stream_paused = false
		arena.terror.set_track("")
		arena.survival_hud.show_clock(ceili(prior_time))
		if time_frozen:
			arena.survival_hud.timer.text += "  •  FROZEN"
	elif duel and not time_frozen and not state.last_survivor:
		prior_time = state.time_left
		state.update_survivors(1)
	arena.survival_hud.banner.visible = has_killer and not time_frozen

func _input(event):
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2):
		set_open(not overlay.visible)
		get_viewport().set_input_as_handled()

func refresh():
	var name_text = arena.profile.resource_name if killer_player else "—"
	if is_instance_valid(arena.hunter):
		name_text = arena.hunter.profile.resource_name
	summary.text = "Killer   %s      /      Survivor bots   %d / 8" % [name_text,arena.allies.size()]
	role_button.text = "Role   ›   "+Roster.PROFILES[Roster.SURVIVORS[role_index]].resource_name
	killer_button.disabled = killer_player
	killer_button.text = "You are Killer" if killer_player else "+ "+Roster.PROFILES[Roster.KILLERS[killer_index]].resource_name
	toggle.text = "Resume Bots" if frozen else "Freeze Bots"
	cooldown.text = "Cooldowns   OFF" if unlimited else "Cooldowns   ON"
	protection.text = "God Mode   ON" if invincible else "God Mode   OFF"

func cycle_role():
	role_index = (role_index+1)%Roster.SURVIVORS.size()
	refresh()

func point(distance: float) -> Vector3:
	var direction: Vector3 = -arena.player.pivot.global_basis.z
	direction.y = 0
	var target: Vector3 = arena.player.position + direction.normalized()*distance
	var nav: RID = arena.routes.navigation_map
	if NavigationServer3D.map_get_iteration_id(nav)>0:
		target = NavigationServer3D.map_get_closest_point(nav,target)
	return target + Vector3.UP*.15

func spawn():
	if arena.allies.size() >= 8: return
	var threat = arena.player if killer_player else arena.hunter
	var bot = arena.spawn_survivor(point(4+arena.allies.size()*1.6),arena.routes,threat,killer_player,Roster.SURVIVORS[role_index])
	arena.allies.append(bot)
	bot.ai_enabled = not frozen
	if killer_player: arena.survival_hud.show_remaining_targets(arena.remaining_targets)
	refresh()

func remove_killer():
	if is_instance_valid(arena.hunter):
		for bot in arena.allies: bot.brain.threat = null
		for node in [arena.hunter_brain,arena.hunter]:
			arena.remove_child(node)
			node.queue_free()
		arena.hunter = null
		arena.hunter_brain = null
	refresh()

func replace_killer():
	if killer_player: return
	remove_killer()
	arena.spawn_hunter(Roster.KILLERS[killer_index],point(14))
	for bot in arena.allies: bot.brain.threat = arena.hunter
	apply_freeze()
	refresh()

func next_killer():
	killer_index = (killer_index+1)%Roster.KILLERS.size()
	replace_killer()

func freeze():
	frozen = not frozen
	apply_freeze()
	refresh()

func apply_freeze():
	for bot in arena.allies: bot.ai_enabled = not frozen
	if is_instance_valid(arena.hunter):
		arena.hunter_brain.set_physics_process(not frozen)
		arena.hunter.controls.stick = Vector2.ZERO
		arena.hunter.controls.fast = false

func kill_nearest():
	var nearest
	var best := INF
	for bot in arena.allies:
		var distance: float = arena.player.position.distance_squared_to(bot.position)
		if distance < best:
			best = distance
			nearest = bot
	if nearest: nearest.health.kill()
	refresh()

func kill_all():
	for bot in arena.allies.duplicate(): bot.health.kill()
	refresh()

func clear_bots():
	remove_killer()
	kill_all()

func restore():
	arena.player.health.heal(arena.player.health.maximum)
	var stamina = arena.player.stamina
	stamina.current = stamina.maximum
	stamina.exhausted = false

func reset_cooldowns():
	var skill = arena.player if killer_player else arena.player.ability
	skill.timers.fill(0)

func toggle_cooldown():
	unlimited = not unlimited
	if unlimited: reset_cooldowns()
	refresh()

func toggle_protection():
	invincible = not invincible
	arena.player.health.invulnerable_left = 1.0 if invincible else 0.0
	refresh()

func _physics_process(_delta):
	update_lms()
	if unlimited: reset_cooldowns()
	if invincible: arena.player.health.invulnerable_left = 1.0
