extends RefCounted
class_name SaveManager

const SAVE_PATH := "user://neon_siege_ascension.cfg"

static func load_data() -> Dictionary:
	var config := ConfigFile.new()
	var error := config.load(SAVE_PATH)
	if error != OK:
		return {"best_wave": 0, "total_kills": 0, "runs_played": 0, "bosses_defeated": 0}
	return {
		"best_wave": int(config.get_value("career", "best_wave", 0)),
		"total_kills": int(config.get_value("career", "total_kills", 0)),
		"runs_played": int(config.get_value("career", "runs_played", 0)),
		"bosses_defeated": int(config.get_value("career", "bosses_defeated", 0))
	}

static func save_data(data: Dictionary) -> void:
	var config := ConfigFile.new()
	config.set_value("career", "best_wave", int(data.get("best_wave", 0)))
	config.set_value("career", "total_kills", int(data.get("total_kills", 0)))
	config.set_value("career", "runs_played", int(data.get("runs_played", 0)))
	config.set_value("career", "bosses_defeated", int(data.get("bosses_defeated", 0)))
	config.save(SAVE_PATH)
