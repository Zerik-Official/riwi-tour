## Sends the registration of the interest form to the backend with [HTTPRequest].
##
## One request runs at a time. The body is built by the caller and is never logged.
class_name RegistrationClient
extends Node

## Emitted when the backend answered or the attempt failed.
signal finished(result: RegistrationResult)

const _PATH: String = "/registrations"
const _TIMEOUT_SECONDS: float = 15.0

var _base_url: String = ""
var _request: HTTPRequest
var _busy: bool = false

## Whether a request is in flight.
var is_busy: bool:
	get:
		return _busy


func _ready() -> void:
	_request = HTTPRequest.new()
	_request.timeout = _TIMEOUT_SECONDS
	_request.body_size_limit = 65536
	_request.request_completed.connect(_on_request_completed)
	add_child(_request)


## Sets the origin of the backend, such as [code]https://host[/code]. An empty origin disables the client.
func configure(base_url: String) -> void:
	_base_url = base_url.trim_suffix("/")


## Whether a backend was configured, so a registration can be sent.
func is_available() -> bool:
	return not _base_url.is_empty()


## Sends [param body]. Does nothing while another request is in flight. A request that cannot even start is reported
## as a network error.
func submit(body: Dictionary) -> void:
	if _busy or not is_available():
		return
	_busy = true
	var headers: PackedStringArray = ["Content-Type: application/json", "Accept: application/json"]
	if _request.request(_base_url + _PATH, headers, HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		_busy = false
		finished.emit(RegistrationResult.from_response(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedByteArray()))


## Abandons the request in flight, if any, without reporting it.
func cancel() -> void:
	if _busy:
		_request.cancel_request()
		_busy = false


func _on_request_completed(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	finished.emit(RegistrationResult.from_response(result, status, body))
