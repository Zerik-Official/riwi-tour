## Describes the device and the last time the game closed by itself, in a text that the visitor can copy and send. It
## carries no identifier of the visitor and is never sent by the game.
class_name CrashReport
extends RefCounted

const _LOG_FOLDER: String = "user://logs"
const _CURRENT_LOG: String = "godot.log"
const _LOG_LINES: int = 40
const _IDENTIFIER: String = "[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}"
const _EXIT_REASONS_API: int = 30
## First Android version that can read a whole stream in one call.
const _READ_ALL_API: int = 33
const _NATIVE_CRASH: int = 5
const _TRACE_ENTRIES: int = 24
const _TRACE_ENTRY: String = "[\\x20-\\x7E]*(?:\\.so|SIG[A-Z]{3,4}|SEGV_|[Aa]bort)[\\x20-\\x7E]*"
## Reasons of [code]android.app.ApplicationExitInfo[/code] that mean the game did not close on purpose.
const _BAD_EXITS: Dictionary[int, String] = {
	2: "SIGNALED", 3: "LOW_MEMORY", 4: "CRASH", 5: "CRASH_NATIVE", 6: "ANR", 7: "INITIALIZATION_FAILURE",
	9: "EXCESSIVE_RESOURCE_USAGE",
}


## Returns the report of a start that stopped at [param stage] with the graphics [param quality].
static func compose(stage: String, quality: String) -> String:
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	var lines: PackedStringArray = [
		"RIWI Tour %s · Godot %s" % [version, Engine.get_version_info()["string"]],
		"%s %s · %s" % [OS.get_name(), OS.get_version(), OS.get_model_name()],
		"GPU: %s · %s · %s" % [
			RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(),
			RenderingServer.get_video_adapter_api_version(),
		],
		"Renderer: %s · %s" % [
			RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(),
		],
		"Quality: %s · Stage: %s" % [quality, stage if not stage.is_empty() else "finished"],
	]
	var exit: String = last_exit()
	if not exit.is_empty():
		lines.append("Exit: " + exit)
	lines.append("")
	lines.append_array(_last_log_lines())
	return RegEx.create_from_string(_IDENTIFIER).sub("\n".join(lines), "<id>", true)


## Returns why Android closed the game the last time when it was not on purpose, or an empty string. Other systems and
## Android versions before 11 do not tell it.
static func last_exit() -> String:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return ""
	var version: JavaClass = JavaClassWrapper.wrap("android.os.Build$VERSION")
	if version == null or int(version.SDK_INT) < _EXIT_REASONS_API:
		return ""
	var context: JavaObject = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	var manager: JavaObject = context.getSystemService("activity")
	var exits: JavaObject = manager.getHistoricalProcessExitReasons(context.getPackageName(), 0, 1)
	if exits == null or int(exits.size()) == 0:
		return ""
	var exit: JavaObject = exits.iterator().next()
	var reason: int = int(exit.getReason())
	if not _BAD_EXITS.has(reason):
		return ""
	var summary: String = "%s · status %d · %d MB · %s" % [
		_BAD_EXITS[reason], int(exit.getStatus()), int(exit.getPss()) / 1024, str(exit.getDescription()),
	]
	if reason == _NATIVE_CRASH and int(version.SDK_INT) >= _READ_ALL_API:
		var stream: JavaObject = exit.getTraceInputStream()
		if stream != null:
			summary += "\n" + "\n".join(trace_entries(stream.readAllBytes()))
			stream.close()
	return summary


## Returns the signal and the libraries named in [param trace], the binary record that Android keeps of a native crash.
## The first libraries are the ones that were running.
static func trace_entries(trace: PackedByteArray) -> PackedStringArray:
	var readable: PackedByteArray = trace.duplicate()
	for index: int in readable.size():
		if readable[index] < 0x20 or readable[index] > 0x7E:
			readable[index] = 0x0A
	var entries: PackedStringArray = []
	for found: RegExMatch in RegEx.create_from_string(_TRACE_ENTRY).search_all(readable.get_string_from_ascii()):
		var entry: String = found.get_string().strip_edges()
		if not entries.has(entry):
			entries.append(entry)
		if entries.size() == _TRACE_ENTRIES:
			break
	return entries


static func _last_log_lines() -> PackedStringArray:
	var newest: String = ""
	for file: String in DirAccess.get_files_at(_LOG_FOLDER):
		if file.ends_with(".log") and file != _CURRENT_LOG and file > newest:
			newest = file
	if newest.is_empty():
		return []
	var lines: PackedStringArray = FileAccess.get_file_as_string(_LOG_FOLDER.path_join(newest)).strip_edges().split("\n")
	return lines.slice(maxi(0, lines.size() - _LOG_LINES))
