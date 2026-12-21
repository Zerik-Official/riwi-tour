## Collects the analytics events of the experience and delivers them to the backend over the existing connection.
##
## [method emit] validates an event against the [EventCatalog] and queues it. A batch leaves every 2 seconds, as soon as
## 20 events wait, or at once for the events that end the visit. An event stays queued, also in the browser storage,
## until the backend acknowledges it, so a lost connection or a reload never loses it and a retry never counts it
## twice. Nothing in here blocks the render loop or raises an error to the visitor.
class_name AnalyticsEmitter
extends Node

## Emitted when an event was accepted into the queue.
signal event_queued(type: String)

const BATCH_INTERVAL: float = 2.0
const IMMEDIATE_COUNT: int = 20
const MAX_BATCH: int = 50
const MAX_QUEUED: int = 200
const MAX_AGE_SECONDS: float = 86400.0
const MAX_EVENTS_PER_SECOND: float = 10.0
const MAX_BURST: float = 50.0
const ACK_TIMEOUT: float = 10.0
const PERSIST_INTERVAL: float = 2.0
const QUEUE_KEY: String = "riwi_event_queue"
const DEFAULT_RETRY_SECONDS: float = 5.0

var _connection: BackendConnection
var _clock: ServerClock
var _queue: EventQueue
var _is_enabled: bool = false
var _is_session_open: bool = false
var _flush_requested: bool = false
var _in_flight: Dictionary = {}
var _batch_sent_at: float = 0.0
var _pending_since: float = -1.0
var _paused_until: float = 0.0
var _persist_countdown: float = PERSIST_INTERVAL
var _tokens: float = MAX_BURST
var _rate_dropped: int = 0
var _accepted_total: int = 0
var _rejected_total: int = 0
var _warned_codes: Dictionary = {}
var _last_event: Dictionary = {}

## Clock corrected with the server time, shared with the other analytics senders.
var clock: ServerClock:
	get:
		return _clock

## Events waiting for the backend.
var queue_size: int:
	get:
		return 0 if _queue == null else _queue.size

## Events dropped because of the queue cap, their age or the rate limit.
var dropped_count: int:
	get:
		return _rate_dropped + (0 if _queue == null else _queue.dropped_count)

## Events the backend acknowledged as accepted since the start.
var accepted_count: int:
	get:
		return _accepted_total

## Events the backend rejected since the start.
var rejected_count: int:
	get:
		return _rejected_total

## The last event accepted into the queue, as it travels to the backend, or an empty dictionary.
var last_event: Dictionary:
	get:
		return _last_event

## [code]true[/code] while events are being collected.
var is_enabled: bool:
	get:
		return _is_enabled


func _process(delta: float) -> void:
	if _queue == null:
		return
	_tokens = minf(_tokens + delta * MAX_EVENTS_PER_SECOND, MAX_BURST)
	_persist_countdown -= delta
	if _persist_countdown <= 0.0:
		_persist_countdown = PERSIST_INTERVAL
		_queue.persist()
	_try_send()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if _queue != null:
			_queue.persist()


## Prepares the emitter to use [param connection], keep its queue in [param storage] and read time from [param clock].
func setup(connection: BackendConnection, storage: BrowserStorage, clock_value: ServerClock) -> void:
	_connection = connection
	_clock = clock_value
	_queue = EventQueue.new(storage, QUEUE_KEY, "event_id", MAX_QUEUED, MAX_AGE_SECONDS)
	_connection.status_changed.connect(_on_status_changed)
	_connection.message_received.connect(_on_message)


## Starts collecting events for the visit of [param visitor_uuid]. With [param backend_enabled] [code]false[/code],
## which means no backend URL is configured, events are dropped and never queued.
func start(backend_enabled: bool) -> void:
	_is_enabled = backend_enabled
	if _is_enabled:
		_queue.load_persisted(_clock.local_now())
		_mark_pending()


## Validates and queues an event of [param type] with [param properties]. Returns [code]true[/code] when it was queued.
func emit(type: String, properties: Dictionary = {}) -> bool:
	if not _is_enabled:
		return false
	var problem: String = EventCatalog.validate(type, properties)
	if not problem.is_empty():
		_report_invalid(problem)
		return false
	if not _take_token() and not EventCatalog.is_protected(type):
		_rate_dropped += 1
		return false
	var event: Dictionary = {
		"event_id": UuidV4.generate(),
		"type": type,
		"occurred_at": _clock.now(),
		"properties": properties.duplicate(true),
	}
	_queue.push(event, _clock.local_now())
	_last_event = event
	_mark_pending()
	if EventCatalog.is_immediate(type) or _queue.size >= IMMEDIATE_COUNT:
		_flush_requested = true
	event_queued.emit(type)
	return true


## Sends the waiting events at once, without waiting for the next batch. Does nothing without an open session.
func flush_now() -> void:
	_flush_requested = true
	_try_send()


## Writes the queue to the storage right away. Called when the page is about to be hidden or closed.
func persist_now() -> void:
	if _queue != null:
		_queue.persist()


func _mark_pending() -> void:
	if _pending_since < 0.0 and _queue.size > 0:
		_pending_since = _clock.local_now()


func _take_token() -> bool:
	if _tokens < 1.0:
		return false
	_tokens -= 1.0
	return true


func _report_invalid(problem: String) -> void:
	if OS.has_feature("editor"):
		push_error("[Analytics] rejected event: %s" % problem)
	elif not _warned_codes.has(problem):
		_warned_codes[problem] = true
		print("[Analytics] rejected event: %s" % problem)


func _try_send() -> void:
	if not _is_enabled or not _is_session_open:
		return
	var now: float = _clock.local_now()
	if now < _paused_until:
		return
	if not _in_flight.is_empty() and now - _batch_sent_at > ACK_TIMEOUT:
		_in_flight.clear()
	var batch: Array[Dictionary] = _queue.peek(MAX_BATCH, _in_flight)
	if batch.is_empty():
		_flush_requested = false
		return
	_mark_pending()
	var is_due: bool = _flush_requested or batch.size() >= IMMEDIATE_COUNT or now - _pending_since >= BATCH_INTERVAL
	if not is_due:
		return
	if _connection.send_message({"type": "events", "events": batch}):
		for event: Dictionary in batch:
			_in_flight[event["event_id"]] = true
		_batch_sent_at = now
		_pending_since = -1.0
		_flush_requested = false


func _on_status_changed(status: BackendConnection.Status) -> void:
	if status == BackendConnection.Status.CONNECTED:
		return
	_is_session_open = false
	_in_flight.clear()


func _on_message(message: Dictionary) -> void:
	match message.get("type"):
		"session":
			_open_session(message)
		"events_ack":
			_handle_ack(message)
		"error":
			_handle_error(message)


func _open_session(message: Dictionary) -> void:
	var server_time: Variant = message.get("server_time")
	if server_time is float or server_time is int:
		_clock.sync(float(server_time))
	_is_session_open = true
	_in_flight.clear()
	_flush_requested = _queue != null and _queue.size > 0


func _handle_ack(message: Dictionary) -> void:
	var done: Array = []
	var accepted: Variant = message.get("accepted")
	if accepted is Array:
		done.append_array(accepted)
		_accepted_total += accepted.size()
	var rejected: Variant = message.get("rejected")
	if rejected is Array:
		for entry: Variant in rejected:
			if entry is Dictionary and entry.has("event_id"):
				done.append(entry["event_id"])
				_rejected_total += 1
				print("[Analytics] backend rejected %s: %s" % [entry["event_id"], entry.get("code", "unknown")])
	_queue.remove(done)
	for id: Variant in done:
		_in_flight.erase(id)


func _handle_error(message: Dictionary) -> void:
	if message.get("code") != "rate_limited":
		return
	var retry: Variant = message.get("retry_after_seconds")
	var seconds: float = float(retry) if retry is float or retry is int else DEFAULT_RETRY_SECONDS
	_paused_until = _clock.local_now() + seconds
	_in_flight.clear()
