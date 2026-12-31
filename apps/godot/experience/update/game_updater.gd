## Looks for a newer version of the installed game in the releases of the repository, downloads it and installs it.
##
## Only the exported builds of [constant _ASSETS] look for updates: the web always serves the last version. Android
## does not let a game replace itself, so there the visitor downloads the file in the browser and installs it. Without a connection or a newer version nothing happens. The downloaded file is
## only installed when its SHA-256 is the one that GitHub publishes.
class_name GameUpdater
extends Node

const _LATEST_RELEASE_URL: String = "https://api.github.com/repos/Zerik-Official/riwi-tour/releases/latest"
const _ASSETS: Dictionary[String, String] = {
	"Windows": "riwi-tour-windows-x86_64.exe",
	"Linux": "riwi-tour-linux-x86_64",
	"Android": "riwi-tour-android.apk",
}
const _CHECK_TIMEOUT_SECONDS: float = 10.0

## Prompt that offers the update and shows its progress.
@export var prompt: UpdatePrompt

var _release: ReleaseInfo
var _download: HTTPRequest


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func _process(_delta: float) -> void:
	var total: int = _download.get_body_size()
	prompt.show_progress(float(_download.get_downloaded_bytes()) / total if total > 0 else 0.0)


## Asks for the last release, and offers it to the visitor when it is newer than the running game.
func start() -> void:
	if not OS.has_feature("template") or not _ASSETS.has(OS.get_name()):
		return
	prompt.update_chosen.connect(_on_update_chosen)
	prompt.page_requested.connect(func() -> void: OS.shell_open(_release.page_url if _can_install() else _release.download_url))
	var request: HTTPRequest = _create_request(_on_release_received)
	request.timeout = _CHECK_TIMEOUT_SECONDS
	request.request(_LATEST_RELEASE_URL, PackedStringArray(["Accept: application/vnd.github+json"]))


func _on_release_received(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	_release = ReleaseInfo.from_response(JSON.parse_string(body.get_string_from_utf8()), _ASSETS[OS.get_name()])
	if _release != null and _release.is_newer_than(str(ProjectSettings.get_setting("application/config/version", ""))):
		prompt.show_offer(_release.version, _can_install())


func _can_install() -> bool:
	return not OS.has_feature("mobile")


func _on_update_chosen() -> void:
	_download = _create_request(_on_download_completed)
	_download.use_threads = true
	_download.download_file = UpdateInstallation.package_path(OS.get_executable_path())
	if _download.request(_release.download_url) != OK:
		_fail("the download could not start")
		return
	set_process(true)


func _on_download_completed(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	set_process(false)
	var executable: String = OS.get_executable_path()
	var package: String = UpdateInstallation.package_path(executable)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("the download failed (result %d, status %d)" % [result, code])
	elif FileAccess.get_sha256(package) != _release.sha256:
		_fail("the downloaded file is not the published one")
	elif UpdateInstallation.start(package, executable) != OK:
		_fail("the new version could not be started")
	else:
		get_tree().quit()


func _fail(reason: String) -> void:
	push_warning("[Update] %s" % reason)
	UpdateInstallation.clean(OS.get_executable_path())
	prompt.show_failure()


func _create_request(on_completed: Callable) -> HTTPRequest:
	var request: HTTPRequest = HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(on_completed)
	request.request_completed.connect(request.queue_free.unbind(4))
	return request
