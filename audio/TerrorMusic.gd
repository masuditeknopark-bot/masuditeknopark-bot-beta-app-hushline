extends AudioStreamPlayer
const PHASE_1_RADIUS := 59.1
const CHASE_RADIUS := 16.0

const KILLER_TRACKS := {"c00lkidd":"c00lkidd", "whimsical":"whimsical", "p4rtypwny":"p4rtypwny", "1x1x1x1":"1x1x1x1", "Hacklord":"hacklord", "Azure":"azure", "Rochas313":"rochas", "Flower":"flower", "Noli":"noli", "The Stalker":"RAVAGE_Chase"}
const LMS_TRACKS := {"Caretaker":"lms_caretaker", "Noob":"lms_noob", "Soldier":"lms_soldier"}
var current_track := ""
var chase_left := 0.0

static func killer_name(killer) -> String:
	if is_instance_valid(killer) and killer.get("disguised") == true:
		return ""
	if not is_instance_valid(killer):
		return ""
	if killer.profile.resource_name == "The Stalker" and killer.get("cloak") != null and killer.cloak > 0.0:
		return ""
	if killer.profile.resource_name == "1x1x1x1" and is_instance_valid(killer.get("avatar")) and killer.avatar.get_meta("hacklord", false):
		return "Hacklord"
	if killer.profile.resource_name == "c00lkidd" and is_instance_valid(killer.get("avatar")):
		if killer.avatar.get_meta("p4rtypwny", false):
			return "p4rtypwny"
		if killer.avatar.get_meta("ready_or_not", false):
			return "whimsical"
	return killer.profile.resource_name

static func last_survivor_theme(round_state, killer, candidates: Array) -> String:
	if not is_instance_valid(round_state) or round_state.ended or not round_state.last_survivor:
		return ""
	for candidate in candidates:
		if is_instance_valid(candidate) and candidate != killer and candidate.health.current > 0:
			return candidate.profile.resource_name
	return "silent"

static func music_survivor(listener, killer, candidates: Array):
	if not is_instance_valid(killer) or listener != killer:
		return listener
	if not KILLER_TRACKS.has(killer_name(killer)) or killer.health.current <= 0:
		return null
	var nearest
	var radius := PHASE_1_RADIUS * (2.0 if killer_name(killer) in ["Azure","Rochas313"] else 1.0)
	var best := radius * radius
	for candidate in candidates:
		if not is_instance_valid(candidate) or candidate == killer or candidate.health.current <= 0:
			continue
		if candidate.condition.is_invisible() and candidate.reveal_left <= 0.0:
			continue
		var distance: float = killer.global_position.distance_squared_to(candidate.global_position)
		if distance < best:
			best = distance
			nearest = candidate
	return nearest

static func threat_distance(listener, killer) -> float:
	if not is_instance_valid(listener) or not is_instance_valid(killer) or listener == killer:
		return INF
	if not KILLER_TRACKS.has(killer_name(killer)) or killer.health.current <= 0 or listener.health.current <= 0:
		return INF
	return listener.global_position.distance_to(killer.global_position)

static func chase_started(listener, killer, distance: float) -> bool:
	var radius := CHASE_RADIUS * (2.0 if killer_name(killer) in ["Azure","Rochas313"] else 1.0)
	if distance > radius or distance <= 0:
		return false
	var toward: Vector3 = killer.global_position.direction_to(listener.global_position)
	var forward: Vector3 = -killer.pivot.global_basis.z
	return forward.dot(toward) > .55 and (killer.casting == 0 or killer.swing_left > 0 or killer.dash_left > 0)

func update_music(distance: float, chase: bool, delta: float, killer: String = "", lms: String = ""):
	if not lms.is_empty():
		chase_left = 0.0
		volume_db = 0.0
		var theme: String = "" if lms == "silent" else LMS_TRACKS.get(lms,"lms_default")
		if killer in ["c00lkidd", "whimsical", "p4rtypwny"] and lms == "007n7":
			theme = "lms_plead"
		set_track("res://audio/"+theme+".mp3" if not theme.is_empty() else "")
		return
	chase_left = 3.0 if chase else maxf(0.0,chase_left-delta)
	var prefix: String = KILLER_TRACKS.get(killer,"")
	var scale := 2.0 if killer in ["Azure","Rochas313"] else 1.0
	var normalized := distance / scale
	volume_db = 0.0
	if prefix.is_empty() or normalized >= PHASE_1_RADIUS:
		chase_left = 0.0
		set_track("")
		return
	if killer in ["Flower","The Stalker"]:
		set_track("res://audio/"+prefix+".mp3" if normalized <= CHASE_RADIUS or chase_left > 0 else "")
		return
	var layer := "phase1"
	if normalized <= CHASE_RADIUS or chase_left > 0:
		layer = "chase"
	elif normalized <= 22.0 and killer != "Azure":
		layer = "phase3"
	elif normalized <= 40.9:
		layer = "phase2"
	else:
		volume_db = linear_to_db(clampf((PHASE_1_RADIUS-normalized)/8.4,.001,1.0))
	var extension := ".ogg" if killer == "c00lkidd" and layer == "chase" else ".mp3"
	set_track("res://audio/"+prefix+"_"+layer+extension)

func set_track(path: String):
	if current_track == path:
		return
	stop()
	current_track = path
	var channel := "LMS" if path.begins_with("res://audio/lms_") else "Chase"
	if AudioServer.get_bus_index(channel) >= 0:
		bus = channel
	if DisplayServer.get_name() == "headless" or path.is_empty() or not ResourceLoader.exists(path):
		return
	stream = load(path)
	if stream is AudioStreamMP3 or stream is AudioStreamOggVorbis:
		stream.loop = path != "res://audio/lms_caretaker.mp3"
		play()

var captions

func _process(_delta: float):
	if current_track != "res://audio/lms_caretaker.mp3" or not playing:
		if captions:
			captions.hide()
		return
	if not captions:
		var overlay := CanvasLayer.new()
		overlay.layer = 3
		add_child(overlay)
		captions = preload("res://audio/CaretakerLyrics.gd").new()
		overlay.add_child(captions)
	captions.show_time(get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency())
