extends RefCounted

const Roster := preload("res://characters/Roster.gd")
const NAMES := ["Alpha", "Beta", "Ultra", "Termos"]
const BASE_PORT := 7778
const HOST_SETTINGS := "user://public-server.cfg"
const MAX_PLAYERS := 9
const TOTAL_ACTORS := 10
const COUNTDOWN := 3
enum Preference { RANDOM, SURVIVOR, KILLER }
const PREFERENCES := ["Acak", "Survivor", "Killer"]

static func argument(key: String) -> String:
	var prefix := "--"+key+"="
	for value in OS.get_cmdline_user_args():
		if value.begins_with(prefix):
			return value.trim_prefix(prefix).strip_edges()
	return ""

static func public_host() -> String:
	var address := argument("public-host")
	if address.is_empty():
		address = OS.get_environment("HUSHLINE_PUBLIC_HOST").strip_edges()
	if address.is_empty():
		address = str(ProjectSettings.get_setting("hushline/public/host","")).strip_edges()
	return address

static func saved_host() -> String:
	var settings := ConfigFile.new()
	if settings.load(HOST_SETTINGS) != OK:
		return ""
	return str(settings.get_value("internet","host",""))

static func remember_host(address: String):
	var settings := ConfigFile.new()
	settings.set_value("internet","host",address)
	settings.save(HOST_SETTINGS)

static func valid_host(address: String) -> bool:
	if address.is_valid_ip_address():
		return true
	if address.is_empty() or address.length()>253:
		return false
	var hostname := RegEx.new()
	hostname.compile("^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$")
	return hostname.search(address) != null

# Only the server calls this. Killer volunteers take priority. If no one
# volunteers, everyone on Random and every bot enters the draw.
static func draw(members: Dictionary, preferences: Dictionary, survivors: Dictionary, killers: Dictionary) -> Dictionary:
	var volunteers: Array[int] = []
	var undecided: Array[int] = []
	var roles := {}
	for id in members:
		roles[id] = survivors.get(id,0)
		match preferences.get(id,Preference.RANDOM):
			Preference.KILLER:
				volunteers.append(id)
			Preference.RANDOM:
				undecided.append(id)
	for n in range(1,TOTAL_ACTORS-members.size()+1):
		roles[-n] = Roster.SURVIVORS.pick_random()
		undecided.append(-n)
	var chosen: int = volunteers.pick_random() if not volunteers.is_empty() else undecided.pick_random()
	roles[chosen] = killers[chosen] if chosen > 0 else Roster.KILLERS.pick_random()
	return {"roles":roles, "killer":chosen}
