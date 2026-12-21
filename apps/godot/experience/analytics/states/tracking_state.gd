## The analytics consent was granted: creates or reuses the visitor identity, creates the session, opens the backend
## connection and tells the page the identity.
## Every time the connection opens, it greets the backend with [code]hello[/code].
class_name TrackingState
extends State

const STATE_NAME: StringName = &"tracking"

var _context: AnalyticsContext
var _backend_url: String
var _lost_at: float = -1.0
var _was_connected: bool = false


func _init(context: AnalyticsContext, backend_url: String) -> void:
	name = STATE_NAME
	_context = context
	_backend_url = backend_url


func enter() -> void:
	_context.identity = VisitorIdentity.load_or_create(_context.storage)
	_context.session_id = UuidV4.generate()
	print("[Analytics] visitor uuid=%s (%s) session=%s" % [
		_context.identity.uuid, "new" if _context.identity.is_new else "returning", _context.session_id
	])
	_context.emitter.start(not _backend_url.is_empty())
	_context.heartbeat.begin(Time.get_ticks_msec() / 1000.0)
	_context.exit_reporter.begin(
		_context.identity.uuid, _context.session_id, _context.experience_version, _backend_url
	)
	_context.emitter.emit("experience_started", {
		"is_new_visitor": _context.identity.is_new,
		"load_ms": Time.get_ticks_msec(),
		"platform": ClientInfo.platform(),
		"device_class": ClientInfo.device_class(),
	})
	_context.bridge.announce_ready(_context.identity.uuid, _context.session_id, _context.experience_version)
	_context.connection.status_changed.connect(_on_connection_status_changed)
	_context.connection.open(_backend_url)


func exit() -> void:
	if _context.connection.status_changed.is_connected(_on_connection_status_changed):
		_context.connection.status_changed.disconnect(_on_connection_status_changed)


func _on_connection_status_changed(new_status: BackendConnection.Status) -> void:
	print("[Backend] status=%s" % BackendConnection.Status.keys()[new_status])
	_track_connection(new_status)
	if new_status != BackendConnection.Status.CONNECTED:
		return
	_context.connection.send_message({
		"type": "hello",
		"uuid": _context.identity.uuid,
		"session_id": _context.session_id,
		"experience_version": _context.experience_version,
		"client": ClientInfo.describe(),
	})


func _track_connection(new_status: BackendConnection.Status) -> void:
	var now: float = _context.emitter.clock.local_now()
	if new_status == BackendConnection.Status.RETRYING and _lost_at < 0.0:
		_lost_at = now
		_context.emitter.emit("connection_lost", {"reason": "closed" if _was_connected else "connect_failed"})
	elif new_status == BackendConnection.Status.CONNECTED:
		_was_connected = true
		if _lost_at >= 0.0:
			_context.emitter.emit("connection_restored", {
				"offline_seconds": int(now - _lost_at),
				"queued_events": _context.emitter.queue_size,
			})
			_lost_at = -1.0
