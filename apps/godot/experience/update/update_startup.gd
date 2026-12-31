## Autoload that finishes an update before the world starts.
##
## When the game was started to take the place of an older executable, it waits for that one to close, replaces it, opens
## it and quits. Otherwise it only deletes the files of the last update.
class_name UpdateStartup
extends Node

const _WAIT_SECONDS: float = 30.0
const _RETRY_MILLISECONDS: int = 250
const _CLEAN_DELAY_SECONDS: float = 5.0


func _ready() -> void:
	if not OS.has_feature("template") or OS.has_feature("web") or OS.has_feature("mobile"):
		return
	var target: String = UpdateInstallation.requested_target(OS.get_cmdline_user_args())
	if target.is_empty():
		get_tree().create_timer(_CLEAN_DELAY_SECONDS).timeout.connect(
			UpdateInstallation.clean.bind(OS.get_executable_path())
		)
		return
	_replace(target)
	OS.create_process(target, [])
	get_tree().quit()


func _replace(target: String) -> void:
	var error: Error = ERR_BUSY
	var deadline: int = Time.get_ticks_msec() + int(_WAIT_SECONDS * 1000.0)
	while error != OK and Time.get_ticks_msec() < deadline:
		error = UpdateInstallation.replace(OS.get_executable_path(), target)
		if error != OK:
			OS.delay_msec(_RETRY_MILLISECONDS)
	if error != OK:
		push_error("[Update] the game could not be replaced (error %d)" % error)
