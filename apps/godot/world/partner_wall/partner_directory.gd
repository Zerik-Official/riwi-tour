## Keeps the list of partner logos up to date with [code]GET /experience/partners[/code].
##
## The list is requested at start and then every [member refresh_interval] seconds with [code]If-None-Match[/code], so an
## unchanged list costs a [code]304[/code] with no body. A failed attempt never discards the list that is already
## known: the owner simply keeps showing it.
class_name PartnerDirectory
extends Node

## Outcome of the last refresh attempt.
enum RefreshState {
	## No backend URL was configured; the list is never requested.
	DISABLED,
	## No attempt has finished yet.
	WAITING,
	## An attempt is in flight.
	LOADING,
	## The backend answered with a new list.
	UPDATED,
	## The backend answered that the list did not change.
	UNCHANGED,
	## The last attempt failed.
	FAILED,
}

## Emitted when a response carries a list different from the one known. [param partners] is already validated.
signal partners_changed(revision: int, partners: Array[PartnerLogo])
## Emitted when an attempt ends, whatever its outcome. [member state] holds the result.
signal refresh_finished

## Shortest delay allowed between two requests, as agreed with the backend.
const MIN_REFRESH_INTERVAL: float = 60.0
const _PATH: String = "/experience/partners"
const _MAX_BODY_BYTES: int = 262144
const _MAX_PARTNERS: int = 64
const _REQUEST_TIMEOUT: float = 15.0

## Seconds between refreshes. Values below [constant MIN_REFRESH_INTERVAL] are raised to it.
@export_range(60.0, 3600.0, 1.0, "suffix:s") var refresh_interval: float = 300.0

var _base_url: String = ""
var _etag: String = ""
var _request: HTTPRequest
var _timer: Timer
var _revision: int = -1
var _state: RefreshState = RefreshState.DISABLED
var _last_refresh_unix: float = 0.0
var _last_detail: String = ""

## Revision of the list in use, or [code]-1[/code] while none was received.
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

## Extra detail of the last attempt, such as the HTTP status of a failure. May be empty.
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


## Starts requesting the list from the backend at [param base_url], an origin such as [code]https://host[/code].
## An empty URL leaves the directory [constant RefreshState.DISABLED].
func start(base_url: String) -> void:
	_base_url = base_url.trim_suffix("/")
	if _base_url.is_empty():
		_set_outcome(RefreshState.DISABLED, "")
		return
	_state = RefreshState.WAITING
	refresh()


## Requests the list now, unless a request is already running, and schedules the next one.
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
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary or not (parsed as Dictionary).get("partners") is Array:
		_finish(RefreshState.FAILED, "malformed response")
		return
	var data: Dictionary = parsed
	var new_revision: int = int(data.get("revision", 0))
	var new_etag: String = _header_value(headers, "etag")
	if new_revision == _revision:
		_etag = new_etag
		_finish(RefreshState.UNCHANGED, "")
		return
	var partners: Array[PartnerLogo] = _parse_partners(data["partners"])
	_etag = new_etag
	_revision = new_revision
	partners_changed.emit(_revision, partners)
	_finish(RefreshState.UPDATED, "")


func _parse_partners(items: Array) -> Array[PartnerLogo]:
	var partners: Array[PartnerLogo] = []
	for item: Variant in items:
		if partners.size() >= _MAX_PARTNERS:
			break
		if not item is Dictionary:
			continue
		var partner: PartnerLogo = PartnerLogo.from_dictionary(item)
		if partner != null:
			partners.append(partner)
	return partners


func _finish(outcome: RefreshState, detail: String) -> void:
	_set_outcome(outcome, detail)
	var delay: float = maxf(refresh_interval, MIN_REFRESH_INTERVAL)
	if outcome == RefreshState.FAILED:
		delay = MIN_REFRESH_INTERVAL
	_timer.start(delay)
	if outcome == RefreshState.FAILED:
		push_warning("[Partners] refresh failed: %s" % detail)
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
