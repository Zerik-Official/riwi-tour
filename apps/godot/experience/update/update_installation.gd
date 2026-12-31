## Replaces the executable of the game with a downloaded one.
##
## A running program cannot be overwritten, so the downloaded executable does it: the game starts it with
## [method start] and closes, and the new one copies itself over the old one, see [UpdateStartup].
class_name UpdateInstallation
extends RefCounted

const _TARGET_ARGUMENT: String = "--replace-game="
const _PACKAGE_NAME: String = "riwi-tour-update"
const _BACKUP_SUFFIX: String = ".old"


## Returns where the new version of [param executable] is downloaded: next to it, in the same disk.
static func package_path(executable: String) -> String:
	var extension: String = executable.get_extension() if executable.ends_with(".exe") else ""
	return executable.get_base_dir().path_join(_PACKAGE_NAME + ("." + extension if not extension.is_empty() else ""))


## Runs [param package] without a window so it takes the place of [param executable]. The game has to close after it.
static func start(package: String, executable: String) -> Error:
	if not OS.has_feature("windows"):
		var permissions_error: Error = FileAccess.set_unix_permissions(package, 0x1ED as FileAccess.UnixPermissionFlags)
		if permissions_error != OK:
			return permissions_error
	var process: int = OS.create_process(package, ["--headless", "--", _TARGET_ARGUMENT + executable])
	return OK if process > 0 else ERR_CANT_FORK


## Returns the executable that [param arguments] ask to replace, or an empty string when the game starts normally.
static func requested_target(arguments: PackedStringArray) -> String:
	for argument: String in arguments:
		if argument.begins_with(_TARGET_ARGUMENT):
			return argument.trim_prefix(_TARGET_ARGUMENT)
	return ""


## Copies [param package] over [param target]. Fails while [param target] is still running, and puts it back when the
## copy cannot be finished.
static func replace(package: String, target: String) -> Error:
	var backup: String = target + _BACKUP_SUFFIX
	if FileAccess.file_exists(backup):
		DirAccess.remove_absolute(backup)
	var error: Error = DirAccess.rename_absolute(target, backup)
	if error != OK:
		return error
	error = DirAccess.copy_absolute(package, target)
	if error != OK:
		DirAccess.remove_absolute(target)
		DirAccess.rename_absolute(backup, target)
	return error


## Deletes what an update left next to [param executable].
static func clean(executable: String) -> void:
	for path: String in [package_path(executable), executable + _BACKUP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
