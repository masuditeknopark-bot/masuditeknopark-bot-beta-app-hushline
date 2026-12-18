extends AudioStreamPlayer

const TRACKS := [
	"res://audio/c00lkidd_phase1.mp3", "res://audio/c00lkidd_phase2.mp3",
	"res://audio/c00lkidd_phase3.mp3", "res://audio/c00lkidd_chase.ogg"
]
var phase := -1
var chase_left := 0.0

static func music_survivor(listener, killer, candidates: Array):
	if not is_instance_valid(killer) or listener != killer:
		return listener
	if killer.profile.resource_name != "c00lkidd" or killer.health.current <= 0:
		return null
	var nearest
	var best := 42.0 * 42.0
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
	if killer.profile.resource_name != "c00lkidd" or listener.health.current <= 0:
		return INF
	return listener.global_position.distance_to(killer.global_position)

static func chase_started(listener, killer, distance: float) -> bool:
	if distance > 11.2 or distance <= 0:
		return false
	var toward: Vector3 = killer.global_position.direction_to(listener.global_position)
	var forward: Vector3 = -killer.pivot.global_basis.z
	return forward.dot(toward) > .55 and (killer.casting == 0 or killer.swing_left > 0 or killer.dash_left > 0)

func update_music(distance: float, chase: bool, delta: float):
	chase_left = 3.0 if chase else maxf(0.0,chase_left-delta)
	var next := -1
	if distance < 42.0:
		next = 3 if distance <= 3.36 or chase_left > 0 else (2 if distance <= 11.2 else (1 if distance <= 22.4 else 0))
	if next != phase:
		stop()
		phase = next
		if phase >= 0 and ResourceLoader.exists(TRACKS[phase]):
			stream = load(TRACKS[phase])
			if stream is AudioStreamMP3 or stream is AudioStreamOggVorbis:
				stream.loop = true
				play()
	if phase == 0:
		volume_db = linear_to_db(clampf((42.0-distance)/(42.0-33.6),.001,1.0))
	else:
		volume_db = 0.0
