extends RefCounted

# Only the viewer receives these marks. Casting Monitor or Hear never changes
# a target's public reveal timer, its AI, or another peer's view.
static func marked(viewer, actors: Array, mutual_reveal := false) -> Dictionary:
	var result := {}
	if not viewer.alive:
		return result
	var killer: bool = viewer.profile.has_meta("controller")
	var monitor: bool = not killer and viewer.ability.monitor_left > 0
	var listen: bool = not killer and viewer.ability.hearing
	if not killer and viewer.ability.has_method("tagged_allies"):
		for ally in viewer.ability.tagged_allies():
			if ally in actors:
				result[ally] = true
	if not mutual_reveal and not killer and not monitor and not listen:
		return result
	var nearest
	var distance_sq := pow(float(viewer.profile.get_meta("hearing_radius",20.0)),2)
	for other in actors:
		if other == viewer or not other.alive:
			continue
		if mutual_reveal or monitor or (killer and (other.reveal_left > 0 or (viewer.has_method("damage_multiplier") and viewer.damage_multiplier() > 1))):
			result[other] = true
		if listen:
			var d: float = viewer.position.distance_squared_to(other.position)
			if d <= distance_sq:
				distance_sq = d
				nearest = other
	if nearest:
		result[nearest] = true
	return result

static func local_marks(viewer, actors: Array, mutual_reveal := false):
	var visible := marked(viewer,actors,mutual_reveal)
	for other in actors:
		if other.highlighted != visible.has(other):
			other.set_highlight(visible.has(other))

static func status(actor) -> String:
	if actor.has_method("damage_multiplier") and actor.damage_multiplier() > 1:
		return "DEMONIC  %.1f dtk" % actor.demonic_left
	if actor.has_method("entity_status"):
		return actor.entity_status()
	if not actor.condition.atropa.is_empty():
		return "ATROPA  ×%d" % actor.condition.atropa.size()
	if not actor.ability:
		return ""
	if actor.ability.hearing:
		return "HEAR  ·  R untuk berhenti"
	if actor.ability.monitor_left > 0:
		return "MONITOR"
	return actor.ability.status_text

static func show_local(actor, stats):
	var skill = actor.ability if actor.ability else actor
	var label := ""
	if skill.casting >= 0:
		var key := "survivor_labels" if actor.ability else "skill_labels"
		var labels: PackedStringArray = actor.active_labels() if actor.has_method("active_labels") else actor.profile.get_meta(key)
		label = labels[skill.casting]
	var slow: bool = skill.windup_left>0 or actor.condition.slow_left > 0 or (actor.ability != null and actor.ability.hearing)
	stats.show_status(slow,actor.condition.is_invisible(),actor.health.burn_ticks>0,actor.condition.is_stunned())
	stats.show_stamina(actor.stamina.current,actor.ability!=null and actor.ability.boost_left>0,actor.stamina.maximum)
	stats.show_effects(actor.condition.blind_left,label,skill.windup_left,status(actor),actor.condition.darkness_left,actor.condition.flash_left)

# Compatibility rendering ignores GeometryInstance3D.transparency. Change
# the actor's own materials once per transition, retaining the shared colors.
static func ghost(meshes: Array[Node], enabled: bool, noob := false):
	for mesh in meshes:
		if noob and mesh.mesh:
			if enabled and not mesh.has_meta("ghost_restore"):
				var originals := []
				for i in mesh.mesh.get_surface_count():
					originals.append(mesh.get_surface_override_material(i))
					var source := mesh.get_active_material(i) as BaseMaterial3D
					if not source: continue
					var faded := source.duplicate() as BaseMaterial3D
					faded.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
					faded.albedo_color.a *= .15
					mesh.set_surface_override_material(i,faded)
				mesh.set_meta("ghost_restore",[mesh.material_override,mesh.cast_shadow,originals])
				mesh.material_override = null
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif not enabled and mesh.has_meta("ghost_restore"):
				var saved: Array = mesh.get_meta("ghost_restore")
				mesh.material_override = saved[0]
				mesh.cast_shadow = saved[1]
				for i in saved[2].size(): mesh.set_surface_override_material(i,saved[2][i])
				mesh.remove_meta("ghost_restore")
			continue
		var mat := mesh.material_override as StandardMaterial3D
		if mat:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if enabled else BaseMaterial3D.TRANSPARENCY_DISABLED
			mat.albedo_color.a = .25 if enabled else 1.0
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

static func survivor_cooldowns(controls, times: PackedFloat32Array):
	controls.cooldown = ceili(times[0])
	controls.ghost_cooldown = ceili(times[1])
	controls.cola_cooldown = ceili(times[2]) if times.size()>2 else 0
	controls.fourth_cooldown = ceili(times[3]) if times.size()>3 else 0
