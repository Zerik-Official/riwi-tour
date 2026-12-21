## Waits for the analytics decision before anything is read from or written to the browser storage.
## The progress is saved only for visitors who accepted the analytics: after a yes the saved progress is loaded and
## the visitor can resume it, after a no the visitor starts at the respawn point and nothing is saved.
class_name WaitingForConsentState
extends State

const STATE_NAME: StringName = &"waiting_for_consent"

var _context: SessionContext
var _analytics: AnalyticsSession


func _init(context: SessionContext, analytics: AnalyticsSession) -> void:
	name = STATE_NAME
	_context = context
	_analytics = analytics


func enter() -> void:
	_context.visitor.process_mode = Node.PROCESS_MODE_DISABLED
	if _analytics.decision != AnalyticsSession.Decision.PENDING:
		_on_decided.call_deferred(_analytics.decision == AnalyticsSession.Decision.GRANTED)
		return
	_analytics.decided.connect(_on_decided)


func exit() -> void:
	if _analytics.decided.is_connected(_on_decided):
		_analytics.decided.disconnect(_on_decided)


func _on_decided(granted: bool) -> void:
	_context.is_persisting = granted
	if granted:
		_context.local_progress = _context.progress_store.load_progress()
		transition_requested.emit(ChoosingProgressState.STATE_NAME)
	else:
		_context.local_progress = null
		_context.start_progress = null
		transition_requested.emit(ActiveSessionState.STATE_NAME)
