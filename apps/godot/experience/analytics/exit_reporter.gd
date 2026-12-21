## Reports that the visit ended, exactly once.
##
## When the page is closed, reloaded or navigated away the browser fires [code]pagehide[/code]. The reporter then emits
## [code]experience_exited[/code], flushes it over the WebSocket, sends [code]bye[/code] and, as a fallback, the same
## event with [code]navigator.sendBeacon[/code] to [code]POST /analytics/events[/code]. Both carry the same
## [code]event_id[/code], so the backend counts it once. If the page is killed and nothing arrives, the backend closes
## the session by timeout.
class_name ExitReporter
extends Node

const DEFAULT_REASON: String = "page_closed"
const _PAGEHIDE_SCRIPT: String = (
	"window.addEventListener('pagehide', function () {"
	+ " var c = window.riwiPageHide; if (c) { c(); } });"
	+ "document.addEventListener('visibilitychange', function () {"
	+ " if (document.visibilityState === 'hidden') { var c = window.riwiPageHidden; if (c) { c(); } } });"
)

## Returns the room the visitor is in, as the [code]room_id[/code] string; empty while there is none.
var room_provider: Callable = func() -> String: return ""

var _emitter: AnalyticsEmitter
var _connection: BackendConnection
var _heartbeat: HeartbeatSender
var _visitor_uuid: String = ""
var _session_id: String = ""
var _app_version: String = ""
var _rest_origin: String = ""
var _is_active: bool = false
var _is_reported: bool = false
var _callbacks: Array[JavaScriptObject] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("web"):
		return
	var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
	var on_hide: JavaScriptObject = JavaScriptBridge.create_callback(_on_page_hide)
	var on_hidden: JavaScriptObject = JavaScriptBridge.create_callback(_on_page_hidden)
	_callbacks.append_array([on_hide, on_hidden])
	window.riwiPageHide = on_hide
	window.riwiPageHidden = on_hidden
	JavaScriptBridge.eval(_PAGEHIDE_SCRIPT, true)


## Connects the reporter to the services it uses.
func setup(emitter: AnalyticsEmitter, connection: BackendConnection, heartbeat: HeartbeatSender) -> void:
	_emitter = emitter
	_connection = connection
	_heartbeat = heartbeat


## Starts watching the visit of [param visitor_uuid]. [param backend_url] is the WebSocket URL of the backend, from
## which the origin of the beacon is derived.
func begin(visitor_uuid: String, session_id: String, app_version: String, backend_url: String) -> void:
	_visitor_uuid = visitor_uuid
	_session_id = session_id
	_app_version = app_version
	_rest_origin = BackendRestUrl.from_websocket_url(backend_url)
	_is_active = true
	_is_reported = false


## Reports the end of the visit with [param reason]: [code]user_exit[/code], [code]navigated[/code],
## [code]page_closed[/code] or [code]error[/code]. Only the first call has an effect.
func report_exit(reason: String) -> void:
	if not _is_active or _is_reported:
		return
	_is_reported = true
	var accepted: bool = _emitter.emit("experience_exited", {
		"reason": reason,
		"active_seconds": int(_heartbeat.total_active_seconds),
		"last_room_id": str(room_provider.call()),
		"synthetic": false,
	})
	if accepted:
		_emitter.flush_now()
	_connection.send_message({"type": "bye", "reason": reason})
	_emitter.persist_now()
	if accepted:
		_send_beacon(_emitter.last_event)


func _send_beacon(event: Dictionary) -> void:
	if not OS.has_feature("web") or _rest_origin.is_empty():
		return
	var envelope: Dictionary = event.duplicate()
	envelope["visitor_uuid"] = _visitor_uuid
	envelope["session_id"] = _session_id
	envelope["source"] = "experience"
	envelope["app_version"] = _app_version
	var url: String = "%s/analytics/events" % _rest_origin
	var body: String = JSON.stringify({"events": [envelope]})
	JavaScriptBridge.eval("navigator.sendBeacon(%s, %s);" % [JSON.stringify(url), JSON.stringify(body)], true)


func _on_page_hide(_arguments: Array) -> void:
	report_exit(DEFAULT_REASON)


func _on_page_hidden(_arguments: Array) -> void:
	_emitter.persist_now()
