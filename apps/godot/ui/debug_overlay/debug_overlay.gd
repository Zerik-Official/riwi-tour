## Developer overlay toggled with the [code]toggle_debug[/code] action (F1).
## On the web it is also toggled by a [code]{type: "riwi:toggle-debug"}[/code] message from the page of the same
## origin, which is how touch devices without a keyboard open it.
## Shows FPS, the visitor position and rotation, the analytics identity and connection, the last local save,
## the state of the sky (local time, phase, weather condition and the result of the last refresh) and, once bound,
## the state of the partner wall.
## Below the text it lists one button per teleport destination, set with [method set_teleports], and F2, F3... press
## them in order while the overlay is open.
class_name DebugOverlay
extends CanvasLayer

const _TOGGLE_MESSAGE: String = "riwi:toggle-debug"

## Emitted when a teleport button or its F-key is pressed, with the id given to [method set_teleports].
signal teleport_requested(destination: StringName)

@onready var _label: Label = $Panel/Margin/Content/Label
@onready var _teleports: HBoxContainer = $Panel/Margin/Content/Teleports

var _visitor: Visitor
var _session: ExperienceSession
var _environment: EnvironmentSync
var _analytics: AnalyticsSession
var _partner_wall: PartnerWall
var _displays: DisplayDirector
var _message_callback: JavaScriptObject
var _destinations: Array[StringName] = []


func _ready() -> void:
	visible = false
	set_process(false)
	if OS.has_feature("web"):
		_message_callback = JavaScriptBridge.create_callback(_on_page_message)
		JavaScriptBridge.get_interface("window").addEventListener("message", _message_callback)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_debug"):
		toggle()
		get_viewport().set_input_as_handled()
	elif visible and event is InputEventKey and event.pressed and not event.echo:
		var index: int = (event as InputEventKey).keycode - KEY_F2
		if index >= 0 and index < _destinations.size():
			teleport_requested.emit(_destinations[index])
			get_viewport().set_input_as_handled()


## Shows the overlay when it is hidden and hides it otherwise.
func toggle() -> void:
	visible = not visible
	set_process(visible)
	if visible:
		_refresh()


func _process(_delta: float) -> void:
	_refresh()


## Connects the overlay to the visitor, the session and the sky it reports on.
func bind(visitor: Visitor, session: ExperienceSession, environment: EnvironmentSync) -> void:
	_visitor = visitor
	_session = session
	_environment = environment


## Lists one teleport button per entry of [param destinations], which maps an id to the text of its button.
func set_teleports(destinations: Dictionary) -> void:
	for button: Node in _teleports.get_children():
		button.free()
	_destinations.clear()
	for id: StringName in destinations:
		var button: Button = Button.new()
		button.text = "F%d · %s" % [_destinations.size() + 2, destinations[id]]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(teleport_requested.emit.bind(id))
		_teleports.add_child(button)
		_destinations.append(id)


## Connects the overlay to the analytics session whose identity and connection it reports.
func bind_analytics(analytics: AnalyticsSession) -> void:
	_analytics = analytics

## Adds the revision, the loaded logos and the last refresh of [param wall] to the overlay.
func bind_partners(wall: PartnerWall) -> void:
	_partner_wall = wall


## Adds the revision of the catalog of screens and the state of its last refresh to the overlay.
func bind_displays(director: DisplayDirector) -> void:
	_displays = director


func _on_page_message(arguments: Array) -> void:
	var event: JavaScriptObject = arguments[0]
	var origin: String = str(JavaScriptBridge.eval("window.location.origin", true))
	if str(event.origin) != origin or not event.data is JavaScriptObject:
		return
	var data: JavaScriptObject = event.data
	if str(data.type) == _TOGGLE_MESSAGE:
		toggle()


func _refresh() -> void:
	if _visitor == null or _session == null or _environment == null or _analytics == null:
		return
	var position: Vector3 = _visitor.global_position
	var yaw: float = wrapf(_visitor.rotation.y, -PI, PI)
	var room: String = _session.current_room if not _session.current_room.is_empty() else "—"
	var lines: Array[String] = [
		"FPS: %d" % Engine.get_frames_per_second(),
		"Posición: (%.2f, %.2f, %.2f)" % [position.x, position.y, position.z],
		"Rotación: %.1f° (%.3f rad)" % [rad_to_deg(yaw), yaw],
		"Cámara (inclinación): %.1f° (%.3f rad)" % [rad_to_deg(_visitor.camera_pitch), _visitor.camera_pitch],
		"Sala: %s" % room,
		"Analítica: %s" % _analytics_label(),
		"UUID: %s" % _identifier_label(_analytics.visitor_uuid),
		"Sesión: %s" % _identifier_label(_analytics.session_id),
		"Conexión: %s" % _status_label(_analytics.connection_status),
		"Sesión activa: %.0f s · reloj %.0f s · %s · latidos en cola %d" % [
			_analytics.active_seconds, _analytics.wall_seconds, _analytics.visitor_state, _analytics.queued_heartbeats
		],
		"Cola: %d · ack %d · rechazados %d · descartados %d" % [
			_analytics.queue_size, _analytics.accepted_count, _analytics.rejected_count, _analytics.dropped_count
		],
		"Último guardado: %s" % _last_saved_label(),
		"Hora local: %s" % _clock_label(_environment.local_hours),
		"Fase: %s (reportada: %s)" % [EnvironmentSnapshot.phase_name(_environment.phase),
			EnvironmentSnapshot.phase_name(_environment.reported_phase)],
		"Clima: %s" % EnvironmentSnapshot.condition_name(_environment.condition),
		"Entorno: %s" % _environment_status_label(),
	]
	if _partner_wall != null:
		lines.append_array(_partner_lines())
	if _displays != null:
		lines.append(_display_line())
	_label.text = "\n".join(lines)


func _display_line() -> String:
	var directory: DisplayDirectory = _displays.directory
	var revision: String = str(directory.revision) if directory.revision >= 0 else "por defecto"
	var state: String = str(DisplayDirectory.RefreshState.find_key(directory.state)).to_lower()
	if not directory.last_detail.is_empty():
		state += " (%s)" % directory.last_detail
	return "Pantallas: revisión %s · %d en la escena · %s" % [revision, _displays.screen_count, state]


func _partner_lines() -> Array[String]:
	var revision: String = str(_partner_wall.revision) if _partner_wall.revision >= 0 else "muro por defecto"
	return [
		"Aliados: revisión %s · página %d/%d" % [revision, _partner_wall.page + 1, _partner_wall.page_count],
		"Logos cargados: %d de %d · %s" % [_partner_wall.loaded_logo_count, _partner_wall.page_logo_count, _refresh_label()],
	]


func _refresh_label() -> String:
	var elapsed: String = "hace %.0f s" % (Time.get_unix_time_from_system() - _partner_wall.last_refresh_unix)
	match _partner_wall.refresh_state:
		PartnerDirectory.RefreshState.DISABLED:
			return "sin backend"
		PartnerDirectory.RefreshState.WAITING:
			return "sin actualizar"
		PartnerDirectory.RefreshState.LOADING:
			return "actualizando…"
		PartnerDirectory.RefreshState.UPDATED:
			return "actualizado %s" % elapsed
		PartnerDirectory.RefreshState.UNCHANGED:
			return "sin cambios %s" % elapsed
		_:
			return "falló %s (%s)" % [elapsed, _partner_wall.refresh_detail]


func _clock_label(hours: float) -> String:
	var minutes: int = int(hours * 60.0)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func _environment_status_label() -> String:
	if _environment.is_forced:
		return "forzado por ?env="
	match _environment.refresh_status:
		EnvironmentClient.Status.OK:
			return "actualizado hace %.0f s" % (Time.get_unix_time_from_system() - _environment.last_refresh_at)
		EnvironmentClient.Status.FAILED:
			return "falló la última consulta, se conserva el último estado"
		EnvironmentClient.Status.PENDING:
			return "consultando…"
		_:
			return "sin backend, reloj propio"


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
