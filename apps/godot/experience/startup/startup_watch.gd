## Remembers how far the start of the world got, so the next start can tell that the last one never finished. A crash of
## the graphics driver closes the game without any other trace.
class_name StartupWatch
extends RefCounted

const LOADING: String = "loading"
const BUILDING: String = "building"
const DRAWING: String = "drawing"

const _PATH: String = "user://startup.cfg"
const _SECTION: String = "startup"
const _STAGE: String = "stage"


## Records that the start reached [param stage].
static func reach(stage: String) -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value(_SECTION, _STAGE, stage)
	config.save(_PATH)
	print("[Startup] %s" % stage)


## Records that the world works, or that the visitor closed the game on purpose.
static func finish() -> void:
	if FileAccess.file_exists(_PATH):
		DirAccess.remove_absolute(_PATH)


## Returns the stage where the last start stopped, or an empty string when it finished.
static func unfinished_stage() -> String:
	var config: ConfigFile = ConfigFile.new()
	if config.load(_PATH) != OK:
		return ""
	return str(config.get_value(_SECTION, _STAGE, ""))
