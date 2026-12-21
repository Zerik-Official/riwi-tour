## Keeps the catalog of screens and computers up to date with [code]GET /experience/displays[/code].
##
## The catalog is requested at start and then every [member refresh_interval] seconds with [code]If-None-Match[/code], so
## an unchanged catalog costs a [code]304[/code]. A failed attempt never discards the catalog that is already known.
class_name DisplayDirectory
extends Node

## Outcome of the last refresh attempt.
enum RefreshState { DISABLED, WAITING, LOADING, UPDATED, UNCHANGED, FAILED }

## Emitted when a response carries a catalog different from the one known.
signal catalog_changed(catalog: DisplayCatalog)
## Emitted when an attempt ends, whatever its outcome.
signal refresh_finished

const MIN_REFRESH_INTERVAL: float = 15.0
const _PATH: String = "/experience/displays"
const _MAX_BODY_BYTES: int = 262144
const _REQUEST_TIMEOUT: float = 15.0

## Seconds between refreshes. Values below [constant MIN_REFRESH_INTERVAL] are raised to it.
@export_range(15.0, 3600.0, 1.0, "suffix:s") var refresh_interval: float = 60.0

var _base_url: String = ""
var _etag: String = ""
var _request: HTTPRequest
var _timer: Timer
var _revision: int = -1
var _state: RefreshState = RefreshState.DISABLED
var _last_refresh_unix: float = 0.0
var _last_detail: String = ""

## Revision of the catalog in use, or [code]-1[/code] while none was received.
var revision: int:
	get:
		return _revision

## Outcome of the last refresh attempt.
var state: RefreshState:
	get:
		return _state

## Unix time at which the last attempt ended, or zero when none has.
var last_refresh_unix: float:
	get:
		return _last_refresh_unix

## Extra detail of the last attempt, such as the HTTP status of a failure.
var last_detail: String:
	get:
		return _last_detail


func _ready() -> void:
	_request = HTTPRequest.new()
	_request.body_size_limit = _MAX_BODY_BYTES
	_request.timeout = _REQUEST_TIMEOUT
	_request.request_completed.connect(_on_request_completed)
	add_child(_request)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(refresh)
	add_child(_timer)


## Starts requesting the catalog from the backend at [param base_url]. An empty URL leaves the directory disabled.
func start(base_url: String) -> void:
	_base_url = base_url.trim_suffix("/")
	if _base_url.is_empty():
		_set_outcome(RefreshState.DISABLED, "")
		return
	_state = RefreshState.WAITING
	refresh()


## Requests the catalog now, unless a request is already running.
func refresh() -> void:
	if _base_url.is_empty() or _state == RefreshState.LOADING:
		return
	_state = RefreshState.LOADING
	var headers: PackedStringArray = ["Accept: application/json"]
	if not _etag.is_empty():
		headers.append("If-None-Match: %s" % _etag)
	if _request.request(_base_url + _PATH, headers) != OK:
		_finish(RefreshState.FAILED, "request not sent")


func _on_request_completed(result: int, status: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_finish(RefreshState.FAILED, "network error %d" % result)
	elif status == HTTPClient.RESPONSE_NOT_MODIFIED:
		_finish(RefreshState.UNCHANGED, "")
	elif status != HTTPClient.RESPONSE_OK:
		_finish(RefreshState.FAILED, "HTTP %d" % status)
	else:
		_accept(headers, body)


func _accept(headers: PackedStringArray, body: PackedByteArray) -> void:
	var json: JSON = JSON.new()
	var catalog: DisplayCatalog = null
	if json.parse(body.get_string_from_utf8()) == OK and json.data is Dictionary:
		catalog = DisplayCatalog.from_dictionary(json.data)
	if catalog == null:
		_finish(RefreshState.FAILED, "malformed response")
		return
	_etag = _header_value(headers, "etag")
	if catalog.revision == _revision:
		_finish(RefreshState.UNCHANGED, "")
		return
	_revision = catalog.revision
	catalog_changed.emit(catalog)
	_finish(RefreshState.UPDATED, "")


func _finish(outcome: RefreshState, detail: String) -> void:
	_set_outcome(outcome, detail)
	_timer.start(maxf(refresh_interval, MIN_REFRESH_INTERVAL))
	if outcome == RefreshState.FAILED:
		push_warning("[Displays] refresh failed: %s" % detail)
	refresh_finished.emit()


func _set_outcome(outcome: RefreshState, detail: String) -> void:
	_state = outcome
	_last_detail = detail
	_last_refresh_unix = Time.get_unix_time_from_system()


func _header_value(headers: PackedStringArray, name: String) -> String:
	var prefix: String = name.to_lower() + ":"
	for header: String in headers:
		if header.to_lower().begins_with(prefix):
			return header.substr(prefix.length()).strip_edges()
	return ""
