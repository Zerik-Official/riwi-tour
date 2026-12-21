## Measures the play time of the visit and sends one heartbeat per interval to the backend.
##
## The heartbeat is driven by its own clock and not by the frames of the world, so it keeps going while the experience
## is collapsed or the tab is hidden, and then reports [code]hidden[/code] with no active seconds. If the connection
## is down it keeps producing one heartbeat per interval, each with its own [code]occurred_at[/code], and sends them
## in order when the connection returns, so played time is never merged into one large heartbeat.
class_name HeartbeatSender
extends Node

const DEFAULT_INTERVAL: float = 15.0
const MAX_QUEUED: int = 240
const MAX_PER_TICK: int = 10
const DEFAULT_RETRY_SECONDS: float = 5.0
const _WEB_TICK_SCRIPT: String = "window.setInterval(function () { var c = window.riwiHeartbeatTick; if (c) { c(); } }, 1000);"
const _HIDDEN_SCRIPT: String = "document.hidden === true"

var _connection: BackendConnection
var _clock: ServerClock
var _queue: EventQueue
var _timer: PlayTimer
var _interval: float = DEFAULT_INTERVAL
var _started_at: float = 0.0
var _now_seen: float = 0.0
var _next_due: float = 0.0
var _seq: int = 0
var _is_running: bool = false
var _is_session_open: bool = false
var _is_experience_active: bool = false
var _is_collapsed: bool = false
var _paused_until: float = 0.0
var _web_callback: JavaScriptObject = null

## Seconds of play counted since the start of the visit.
var total_active_seconds: float:
	get:
		return 0.0 if _timer == null else _timer.total_active_seconds

## Current state of the visitor: [code]active[/code], [code]idle[/code] or [code]hidden[/code].
var state_name: String:
	get:
		return "hidden" if _timer == null else PlayTimer.presence_name(_timer.presence)

## Seconds since the visit started.
var wall_seconds: float:
	get:
		return 0.0 if _timer == null else maxf(_now_seen - _started_at, 0.0)

## Heartbeats waiting for a connection.
var queued_count: int:
	get:
		return 0 if _queue == null else _queue.size

## Heartbeats dropped because more than [constant MAX_QUEUED] were waiting.
var dropped_count: int:
	get:
		return 0 if _queue == null else _queue.dropped_count


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_web_callback = JavaScriptBridge.create_callback(_on_web_tick)
		JavaScriptBridge.get_interface("window").riwiHeartbeatTick = _web_callback
		JavaScriptBridge.eval(_WEB_TICK_SCRIPT, true)


func _process(_delta: float) -> void:
	if _web_callback == null:
		advance(_now())


func _input(event: InputEvent) -> void:
	if _timer == null:
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion \
			or event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventJoypadButton \
			or event is InputEventJoypadMotion:
		_timer.register_input(_now())


## Connects the sender to [param connection] and to the [param clock] that corrects the times it reports.
func setup(connection: BackendConnection, clock: ServerClock) -> void:
	_connection = connection
	_clock = clock
	_queue = EventQueue.new(BrowserStorage.new(), "", "seq", MAX_QUEUED, EventQueue.NEVER_EXPIRES)
	_connection.status_changed.connect(_on_status_changed)
	_connection.message_received.connect(_on_message)


## Starts measuring the visit at the monotonic time [param now].
func begin(now: float) -> void:
	_timer = PlayTimer.new(now)
	_started_at = now
	_now_seen = now
	_next_due = now + _interval
	_is_running = true


## Tells the sender whether the experience is running, as opposed to waiting for the visitor to choose.
func set_experience_active(is_active: bool) -> void:
	_is_experience_active = is_active


## Tells the sender whether the page collapsed the experience.
func set_collapsed(is_collapsed: bool) -> void:
	_is_collapsed = is_collapsed


## Advances the measurement to the monotonic time [param now] and sends what is ready. Produces one heartbeat for every
## interval that passed, so a late call does not merge them.
func advance(now: float) -> void:
	if not _is_running:
		return
	_now_seen = now
	var hidden: bool = _is_collapsed or _is_tab_hidden()
	_timer.update(now, _is_experience_active, hidden)
	while now >= _next_due:
		_produce(now - _next_due)
		_next_due += _interval
	_flush()


func _produce(lateness: float) -> void:
	_seq += 1
	var seconds: float = snappedf(minf(_timer.take_pending(), _interval), 0.1)
	_queue.push({
		"seq": _seq,
		"occurred_at": _clock.now() - lateness,
		"active_seconds": seconds,
		"state": PlayTimer.presence_name(_timer.presence),
	}, _clock.local_now())


func _flush() -> void:
	if not _is_session_open or _clock.local_now() < _paused_until:
		return
	var sent: int = 0
	for heartbeat: Dictionary in _queue.peek(MAX_PER_TICK):
		var message: Dictionary = heartbeat.duplicate()
		message["type"] = "heartbeat"
		if not _connection.send_message(message):
			return
		_queue.remove([heartbeat["seq"]])
		sent += 1


func _is_tab_hidden() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval(_HIDDEN_SCRIPT, true))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _on_web_tick(_arguments: Array) -> void:
	advance(_now())


func _on_status_changed(status: BackendConnection.Status) -> void:
	if status != BackendConnection.Status.CONNECTED:
		_is_session_open = false


func _on_message(message: Dictionary) -> void:
	match message.get("type"):
		"session":
			var interval: Variant = message.get("heartbeat_interval_seconds")
			if (interval is float or interval is int) and float(interval) >= 1.0 and not _is_interval_locked():
				_interval = float(interval)
				_next_due = _started_at + _interval
			_is_session_open = true
		"error":
			if message.get("code") == "rate_limited":
				var retry: Variant = message.get("retry_after_seconds")
				_paused_until = _clock.local_now() + (
					float(retry) if retry is float or retry is int else DEFAULT_RETRY_SECONDS
				)


func _is_interval_locked() -> bool:
	return _seq > 0
