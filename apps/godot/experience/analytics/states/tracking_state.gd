## The analytics consent was granted: creates or reuses the visitor identity, creates the session, opens the backend
## connection and tells the page the identity.
## Every time the connection opens, it greets the backend with [code]hello[/code].
class_name TrackingState
extends State

const STATE_NAME: StringName = &"tracking"

var _context: AnalyticsContext
var _backend_url: String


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
	_context.bridge.announce_ready(_context.identity.uuid, _context.session_id, _context.experience_version)
	_context.connection.status_changed.connect(_on_connection_status_changed)
	_context.connection.open(_backend_url)


func exit() -> void:
	if _context.connection.status_changed.is_connected(_on_connection_status_changed):
		_context.connection.status_changed.disconnect(_on_connection_status_changed)


func _on_connection_status_changed(new_status: BackendConnection.Status) -> void:
	print("[Backend] status=%s" % BackendConnection.Status.keys()[new_status])
	if new_status != BackendConnection.Status.CONNECTED:
		return
	_context.connection.send_message({
		"type": "hello",
		"uuid": _context.identity.uuid,
		"session_id": _context.session_id,
		"experience_version": _context.experience_version,
		"client": ClientInfo.describe(),
	})
