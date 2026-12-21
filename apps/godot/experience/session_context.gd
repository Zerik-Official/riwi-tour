## Data shared by the states of the experience startup flow.
## Fields are written by the state that owns them and read by the states that follow.
class_name SessionContext
extends RefCounted

## Visitor whose progress is tracked and restored.
var visitor: Visitor
## Local persistence of the visitor progress.
var progress_store: ProgressStore
## Version of the running experience.
var experience_version: String
## [code]true[/code] when the visitor accepted the analytics and the progress may be read and saved.
var is_persisting: bool = false
## Progress found in local storage once the analytics were accepted, [code]null[/code] when none exists.
var local_progress: VisitorProgress = null
## Room the visitor is in, saved with the progress; empty while the visitor is in none.
var current_room: String = VisitorProgress.NO_ROOM
## Progress the visitor starts from; [code]null[/code] starts at the respawn point.
var start_progress: VisitorProgress = null


func _init(
	visitor_value: Visitor,
	store_value: ProgressStore,
	version_value: String
) -> void:
	visitor = visitor_value
	progress_store = store_value
	experience_version = version_value
