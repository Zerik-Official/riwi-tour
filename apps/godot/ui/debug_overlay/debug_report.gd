## State of the experience in words, for the [DebugOverlay]: FPS, the visitor position and rotation, the analytics identity
## and connection, the last local save, the state of the sky (local time, phase, weather condition and the result of the
## last refresh) and, when they are set, the state of the partner wall and of the screens.
class_name DebugReport
extends RefCounted

var visitor: Visitor
var session: ExperienceSession
var environment: EnvironmentSync
var analytics: AnalyticsSession
var partner_wall: PartnerWall
var displays: DisplayDirector


## Lines of the report, or nothing until everything it needs is set.
func lines() -> Array[String]:
	if visitor == null or session == null or environment == null or analytics == null:
		return []
	var position: Vector3 = visitor.global_position
	var yaw: float = wrapf(visitor.rotation.y, -PI, PI)
	var room: String = session.current_room if not session.current_room.is_empty() else "—"
	var report: Array[String] = [
		"FPS: %d" % Engine.get_frames_per_second(),
		"Posición: (%.2f, %.2f, %.2f)" % [position.x, position.y, position.z],
		"Rotación: %.1f° (%.3f rad)" % [rad_to_deg(yaw), yaw],
		"Cámara (inclinación): %.1f° (%.3f rad)" % [rad_to_deg(visitor.camera_pitch), visitor.camera_pitch],
		"Sala: %s" % room,
		"Analítica: %s" % _analytics_label(),
		"UUID: %s" % _identifier_label(analytics.visitor_uuid),
		"Sesión: %s" % _identifier_label(analytics.session_id),
		"Conexión: %s" % _status_label(analytics.connection_status),
		"Sesión activa: %.0f s · reloj %.0f s · %s · latidos en cola %d" % [
			analytics.active_seconds, analytics.wall_seconds, analytics.visitor_state, analytics.queued_heartbeats
		],
		"Cola: %d · ack %d · rechazados %d · descartados %d" % [
			analytics.queue_size, analytics.accepted_count, analytics.rejected_count, analytics.dropped_count
		],
		"Último guardado: %s" % _last_saved_label(),
		"Hora local: %s" % _clock_label(environment.local_hours),
		"Fase: %s (reportada: %s)" % [EnvironmentSnapshot.phase_name(environment.phase),
			EnvironmentSnapshot.phase_name(environment.reported_phase)],
		"Clima: %s" % EnvironmentSnapshot.condition_name(environment.condition),
		"Entorno: %s" % _environment_status_label(),
	]
	if partner_wall != null:
		report.append_array(_partner_lines())
	if displays != null:
		report.append(_display_line())
	return report


func _display_line() -> String:
	var directory: DisplayDirectory = displays.directory
	var revision: String = str(directory.revision) if directory.revision >= 0 else "por defecto"
	var state: String = str(DisplayDirectory.RefreshState.find_key(directory.state)).to_lower()
	if not directory.last_detail.is_empty():
		state += " (%s)" % directory.last_detail
	return "Pantallas: revisión %s · %d en la escena · %s" % [revision, displays.screen_count, state]


func _partner_lines() -> Array[String]:
	var revision: String = str(partner_wall.revision) if partner_wall.revision >= 0 else "muro por defecto"
	return [
		"Aliados: revisión %s · página %d/%d" % [revision, partner_wall.page + 1, partner_wall.page_count],
		"Logos cargados: %d de %d · %s" % [partner_wall.loaded_logo_count, partner_wall.page_logo_count, _refresh_label()],
	]


func _refresh_label() -> String:
	var elapsed: String = "hace %.0f s" % (Time.get_unix_time_from_system() - partner_wall.last_refresh_unix)
	match partner_wall.refresh_state:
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
			return "falló %s (%s)" % [elapsed, partner_wall.refresh_detail]


func _clock_label(hours: float) -> String:
	var minutes: int = int(hours * 60.0)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func _environment_status_label() -> String:
	if environment.is_forced:
		return "forzado"
	match environment.refresh_status:
		EnvironmentClient.Status.OK:
			return "actualizado hace %.0f s" % (Time.get_unix_time_from_system() - environment.last_refresh_at)
		EnvironmentClient.Status.FAILED:
			return "falló la última consulta, se conserva el último estado"
		EnvironmentClient.Status.PENDING:
			return "consultando…"
		_:
			return "sin backend, reloj propio"


func _last_saved_label() -> String:
	if session.last_saved_at <= 0.0:
		return "nunca"
	return "hace %.1f s" % (Time.get_unix_time_from_system() - session.last_saved_at)


func _analytics_label() -> String:
	match analytics.state_name:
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
