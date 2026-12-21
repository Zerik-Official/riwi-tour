## Polls [code]GET /experience/environment[/code] on the backend and reports each answer without ever blocking.
##
## The address comes from the backend WebSocket URL, keeping its scheme family and host. The client never talks to a
## weather provider. A failed attempt logs one warning and is retried after [constant RETRY_SECONDS], and a client
## without a backend URL stays [constant Status.DISABLED].
class_name EnvironmentClient
extends Node

enum Status {
	## No backend URL was configured; nothing is requested.
	DISABLED,
	## The first request has not finished yet.
	PENDING,
	## The last request returned a usable response.
	OK,
	## The last request failed; the last known state is kept.
	FAILED,
}

## Emitted with the decoded body of every successful response.
signal response_received(response: Dictionary)

## Path of the endpoint on the backend host.
const ENDPOINT_PATH: String = "/experience/environment"
## The backend asks clients not to poll more often than this.
const MIN_POLL_SECONDS: float = 60.0
## Seconds before a failed request is tried again.
const RETRY_SECONDS: float = 60.0
const _REQUEST_TIMEOUT_SECONDS: float = 8.0

## Seconds between two requests while the backend answers.
@export_range(60.0, 3600.0, 1.0, "suffix:s") var poll_seconds: float = 300.0

var _url: String = ""
var _request: HTTPRequest
var _countdown: float = 0.0
var _status: Status = Status.DISABLED
var _last_success_at: float = 0.0

## Result of the last request.
var status: Status:
	get:
		return _status

## Unix time of the last usable response, or zero when there was none.
var last_success_at: float:
	get:
		return _last_success_at


func _ready() -> void:
	set_process(false)
	_request = HTTPRequest.new()
	_request.timeout = _REQUEST_TIMEOUT_SECONDS
	_request.request_completed.connect(_on_request_completed)
	add_child(_request)


func _process(delta: float) -> void:
	_countdown -= delta
	if _countdown <= 0.0 and _request.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		_send()


## Starts polling the environment endpoint of the backend whose WebSocket address is [param backend_url].
## An address that cannot be converted leaves the client [constant Status.DISABLED].
func start(backend_url: String) -> void:
	_url = rest_url(backend_url)
	if _url.is_empty():
		_status = Status.DISABLED
		return
	_status = Status.PENDING
	_countdown = 0.0
	set_process(true)


## Stops polling. A request already in flight is cancelled.
func stop() -> void:
	set_process(false)
	_request.cancel_request()
	_status = Status.DISABLED


## Converts the backend WebSocket address into the address of the environment endpoint, or an empty string.
static func rest_url(backend_url: String) -> String:
	var separator: int = backend_url.find("://")
	if separator <= 0:
		return ""
	var scheme: String = backend_url.substr(0, separator).to_lower()
	var rest_scheme: String = {"ws": "http", "wss": "https", "http": "http", "https": "https"}.get(scheme, "")
	var authority: String = backend_url.substr(separator + 3)
	for stop: String in ["/", "?", "#"]:
		var cut: int = authority.find(stop)
		if cut >= 0:
			authority = authority.substr(0, cut)
	if rest_scheme.is_empty() or authority.is_empty():
		return ""
	return "%s://%s%s" % [rest_scheme, authority, ENDPOINT_PATH]


func _send() -> void:
	_countdown = maxf(poll_seconds, MIN_POLL_SECONDS)
	var error: Error = _request.request(_url, PackedStringArray(["Accept: application/json"]))
	if error != OK:
		_fail("request could not start (error %d)" % error)


func _on_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_fail("request failed (result %d)" % result)
		return
	if code != 200:
		_fail("unexpected status %d" % code)
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary or not (parsed as Dictionary).has("local_time"):
		_fail("the body is not an environment object")
		return
	_status = Status.OK
	_last_success_at = Time.get_unix_time_from_system()
	response_received.emit(parsed)


func _fail(reason: String) -> void:
	_status = Status.FAILED
	_countdown = RETRY_SECONDS
	push_warning("[Environment] %s, keeping the last known state" % reason)
