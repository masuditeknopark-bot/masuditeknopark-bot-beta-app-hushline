extends RefCounted

const FILE := "user://settings.cfg"
const DEFAULTS := {
	"language":1, "sensitivity":1.0, "shiftlock":false,
	"main_audio":100, "chase_audio":100, "lms_audio":100,
	"high_render":-1, "processing":0, "higher_shadows":-1,
	"render_distance":0, "resolution_percent":0, "potato":false,
	"show_hitbox":false, "show_collision":false, "show_ping":false, "show_version":false,
	"fps_show":false, "fps_limit":0, "layout":0, "button_size":1.0
}
static var data := {}

static func value(key: String) -> Variant:
	if data.is_empty():
		var config := ConfigFile.new()
		config.load(FILE)
		for option in DEFAULTS:
			data[option] = config.get_value("settings",option,DEFAULTS[option])
	return data[key]

static func update(key: String, setting: Variant):
	value(key)
	data[key] = setting
	var config := ConfigFile.new()
	for option in data:
		config.set_value("settings",option,data[option])
	config.save(FILE)
	if key.ends_with("_audio"):
		apply_audio()

static func phrase(english: String, indonesian: String, japanese: String) -> String:
	return [english,indonesian,japanese][clampi(int(value("language")),0,2)]

static func apply_audio():
	for entry in [["Master","main_audio"],["Chase","chase_audio"],["LMS","lms_audio"]]:
		var index := AudioServer.get_bus_index(entry[0])
		if index < 0:
			AudioServer.add_bus()
			index = AudioServer.bus_count-1
			AudioServer.set_bus_name(index,entry[0])
			AudioServer.set_bus_send(index,"Master")
		var gain := clampf(float(value(entry[1]))/100.0,0.0,1.0)
		AudioServer.set_bus_mute(index,gain == 0.0)
		AudioServer.set_bus_volume_db(index,linear_to_db(maxf(gain,.001)))
