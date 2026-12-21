## Developer overlay toggled with the [code]toggle_debug[/code] action (F1).
## On the web it is also toggled by a [code]{type: "riwi:toggle-debug"}[/code] message from the page of the same
## origin, which is how touch devices without a keyboard open it.
## Shows FPS, the visitor position and rotation, the UUID and the last local save.
class_name DebugOverlay
extends CanvasLayer

const _TOGGLE_MESSAGE: String = "riwi:toggle-debug"

@onready var _label: Label = $Panel/Margin/Label

var _visitor: Visitor
var _session: ExperienceSession
var _analytics: AnalyticsSession
var _message_callback: JavaScriptObject


func _ready() -> void:
	visible = false
	set_process(false)
	if OS.has_feature("web"):
		_message_callback = JavaScriptBridge.create_callback(_on_page_message)
		JavaScriptBridge.get_interface("window").addEventListener("message", _message_callback)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"toggle_debug"):
		return
	toggle()
	get_viewport().set_input_as_handled()


## Shows the overlay when it is hidden and hides it otherwise.
func toggle() -> void:
	visible = not visible
	set_process(visible)
	if visible:
		_refresh()


func _process(_delta: float) -> void:
	_refresh()


## Connects the overlay to the visitor and the session it reports on.
func bind(visitor: Visitor, session: ExperienceSession) -> void:
	_visitor = visitor
	_session = session


## Connects the overlay to the analytics session whose identity and connection it reports.
func bind_analytics(analytics: AnalyticsSession) -> void:
	_analytics = analytics


func _on_page_message(arguments: Array) -> void:
	var event: JavaScriptObject = arguments[0]
	var origin: String = str(JavaScriptBridge.eval("window.location.origin", true))
	if str(event.origin) != origin or not event.data is JavaScriptObject:
		return
	var data: JavaScriptObject = event.data
	if str(data.type) == _TOGGLE_MESSAGE:
		toggle()


func _refresh() -> void:
	if _visitor == null or _session == null or _analytics == null:
		return
	var position: Vector3 = _visitor.global_position
	var yaw: float = wrapf(_visitor.rotation.y, -PI, PI)
	var room: String = _session.current_room if not _session.current_room.is_empty() else "—"
	_label.text = "\n".join([
		"FPS: %d" % Engine.get_frames_per_second(),
		"Posición: (%.2f, %.2f, %.2f)" % [position.x, position.y, position.z],
		"Rotación: %.1f° (%.3f rad)" % [rad_to_deg(yaw), yaw],
		"Cámara (inclinación): %.1f° (%.3f rad)" % [rad_to_deg(_visitor.camera_pitch), _visitor.camera_pitch],
		"Sala: %s" % room,
		"Analítica: %s" % _analytics_label(),
		"UUID: %s" % _identifier_label(_analytics.visitor_uuid),
		"Sesión: %s" % _identifier_label(_analytics.session_id),
		"Conexión: %s" % _status_label(_analytics.connection_status),
		"Último guardado: %s" % _last_saved_label(),
	])


func _last_saved_label() -> String:
	if _session.last_saved_at <= 0.0:
		return "nunca"
	return "hace %.1f s" % (Time.get_unix_time_from_system() - _session.last_saved_at)


func _analytics_label() -> String:
	match _analytics.state_name:
		TrackingState.STATE_NAME:
			return "activa"
		DeclinedState.STATE_NAME:
			return "sin consentimiento"
		_:
			return "esperando consentimiento"


func _identifier_label(value: String) -> String:
	return value if not value.is_empty() else "—"


func _status_label(status: BackendConnection.Status) -> String:
	match status:
		BackendConnection.Status.CONNECTING:
			return "Conectando…"
		BackendConnection.Status.CONNECTED:
			return "Conectado"
		BackendConnection.Status.RETRYING:
			return "Reconectando…"
		_:
			return "Sin backend"
