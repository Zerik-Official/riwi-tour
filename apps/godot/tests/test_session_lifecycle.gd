@tool
extends McpTestSuite

var _mono: Array[float] = [100.0]
var _wall: Array[float] = [1000.0]


class FakeConnection:
	extends BackendConnection

	var sent: Array[Dictionary] = []

	func send_message(message: Dictionary) -> bool:
		if _status != BackendConnection.Status.CONNECTED:
			return false
		sent.append(message)
		return true

	func go(new_status: BackendConnection.Status) -> void:
		_status = new_status
		status_changed.emit(new_status)

	func of_type(type: String) -> Array[Dictionary]:
		return sent.filter(func(message: Dictionary) -> bool: return message["type"] == type)


func suite_name() -> String:
	return "session_lifecycle"


func setup() -> void:
	_mono[0] = 100.0
	_wall[0] = 1000.0


func _sender(connection: FakeConnection) -> HeartbeatSender:
	var sender: HeartbeatSender = HeartbeatSender.new()
	sender.setup(connection, ServerClock.new(func() -> float: return _wall[0]))
	sender.set_experience_active(true)
	sender.begin(_mono[0])
	return sender


func _open_session(connection: FakeConnection, interval: float = 15.0) -> void:
	connection.go(BackendConnection.Status.CONNECTED)
	connection.message_received.emit({"type": "session", "server_time": _wall[0], "heartbeat_interval_seconds": interval})


func _advance(sender: HeartbeatSender, seconds: float, step: float = 1.0) -> void:
	var left: float = seconds
	while left > 0.0:
		var slice: float = minf(step, left)
		_mono[0] += slice
		_wall[0] += slice
		sender.advance(_mono[0])
		left -= slice


func test_play_timer_counts_only_active_time() -> void:
	var timer: PlayTimer = PlayTimer.new(0.0)
	timer.update(10.0, true, false)
	assert_eq(timer.total_active_seconds, 10.0)
	timer.update(20.0, false, false)
	assert_eq(timer.total_active_seconds, 10.0, "not counting while the visitor chooses")
	timer.update(30.0, true, true)
	assert_eq(timer.presence, PlayTimer.Presence.HIDDEN)
	assert_eq(timer.total_active_seconds, 10.0, "not counting while hidden")


func test_play_timer_goes_idle_after_sixty_seconds_and_resumes_with_input() -> void:
	var timer: PlayTimer = PlayTimer.new(0.0)
	timer.update(60.0, true, false)
	assert_eq(timer.presence, PlayTimer.Presence.ACTIVE)
	timer.update(61.0, true, false)
	assert_eq(timer.presence, PlayTimer.Presence.IDLE)
	var before: float = timer.total_active_seconds
	timer.update(80.0, true, false)
	assert_eq(timer.total_active_seconds, before)
	timer.register_input(80.0)
	timer.update(85.0, true, false)
	assert_eq(timer.presence, PlayTimer.Presence.ACTIVE)
	assert_eq(timer.total_active_seconds, before + 5.0)


func test_one_heartbeat_per_interval_with_growing_sequence() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var sender: HeartbeatSender = _sender(connection)
	_open_session(connection)
	sender._timer.register_input(_mono[0])
	for i: int in 3:
		sender._timer.register_input(_mono[0])
		_advance(sender, 15.0)
	var beats: Array[Dictionary] = connection.of_type("heartbeat")
	assert_eq(beats.size(), 3)
	assert_eq(beats.map(func(beat: Dictionary) -> int: return beat["seq"]), [1, 2, 3])
	assert_eq(beats[0]["state"], "active")
	assert_eq(beats[0]["active_seconds"], 15.0)


func test_heartbeat_interval_comes_from_the_session_answer() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var sender: HeartbeatSender = _sender(connection)
	_open_session(connection, 5.0)
	_advance(sender, 10.0)
	assert_eq(connection.of_type("heartbeat").size(), 2)


func test_heartbeats_keep_flowing_as_hidden_while_collapsed() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var sender: HeartbeatSender = _sender(connection)
	_open_session(connection)
	sender.set_collapsed(true)
	_advance(sender, 45.0)
	var beats: Array[Dictionary] = connection.of_type("heartbeat")
	assert_eq(beats.size(), 3)
	for beat: Dictionary in beats:
		assert_eq(beat["state"], "hidden")
		assert_eq(beat["active_seconds"], 0.0)


func test_time_does_not_count_while_the_visitor_is_choosing() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var sender: HeartbeatSender = _sender(connection)
	sender.set_experience_active(false)
	_open_session(connection)
	_advance(sender, 15.0)
	assert_eq(connection.of_type("heartbeat")[0]["active_seconds"], 0.0)
	assert_eq(sender.total_active_seconds, 0.0)


func test_offline_heartbeats_are_queued_one_per_interval_and_sent_in_order() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var sender: HeartbeatSender = _sender(connection)
	_open_session(connection)
	connection.go(BackendConnection.Status.RETRYING)
	for i: int in 4:
		sender._timer.register_input(_mono[0])
		_advance(sender, 15.0)
	assert_eq(connection.of_type("heartbeat").size(), 0)
	assert_eq(sender.queued_count, 4)
	_open_session(connection)
	_advance(sender, 1.0)
	var beats: Array[Dictionary] = connection.of_type("heartbeat")
	assert_eq(beats.size(), 4)
	assert_eq(beats.map(func(beat: Dictionary) -> int: return beat["seq"]), [1, 2, 3, 4])
	for i: int in 3:
		var gap: float = float(beats[i + 1]["occurred_at"]) - float(beats[i]["occurred_at"])
		assert_true(absf(gap - 15.0) < 0.01, "each heartbeat keeps its own occurred_at")
		assert_true(float(beats[i]["active_seconds"]) <= 15.0)
	assert_eq(sender.queued_count, 0)


func test_a_late_tick_still_produces_one_heartbeat_per_interval() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var sender: HeartbeatSender = _sender(connection)
	_open_session(connection)
	sender.set_collapsed(true)
	_advance(sender, 60.0, 60.0)
	assert_eq(connection.of_type("heartbeat").size(), 4)


func test_the_heartbeat_queue_keeps_one_hour() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var sender: HeartbeatSender = _sender(connection)
	sender.set_collapsed(true)
	_advance(sender, 15.0 * 300.0, 15.0)
	assert_eq(sender.queued_count, 240)
	assert_eq(sender.dropped_count, 60)


func test_heartbeats_wait_for_the_session_and_for_a_rate_limit_pause() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var sender: HeartbeatSender = _sender(connection)
	connection.go(BackendConnection.Status.CONNECTED)
	_advance(sender, 15.0)
	assert_eq(connection.of_type("heartbeat").size(), 0)
	connection.message_received.emit({"type": "session", "server_time": _wall[0], "heartbeat_interval_seconds": 15})
	connection.message_received.emit({"type": "error", "code": "rate_limited", "retry_after_seconds": 10})
	_advance(sender, 5.0)
	assert_eq(connection.of_type("heartbeat").size(), 0)
	_advance(sender, 6.0)
	assert_eq(connection.of_type("heartbeat").size(), 1)


func _reporter(connection: FakeConnection) -> Array:
	var clock: ServerClock = ServerClock.new(func() -> float: return _wall[0])
	var emitter: AnalyticsEmitter = AnalyticsEmitter.new()
	emitter.setup(connection, BrowserStorage.new(), clock)
	emitter.start(true)
	var sender: HeartbeatSender = HeartbeatSender.new()
	sender.setup(connection, clock)
	var reporter: ExitReporter = ExitReporter.new()
	reporter.setup(emitter, connection, sender)
	reporter.begin("3b1f6c2e-9a4d-4e0b-8c71-5d2a9e0f4b63", "11111111-2222-4333-8444-555555555555", "0.1.0", "")
	return [reporter, emitter]


func test_the_exit_is_reported_once_with_bye() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var saved: String = BrowserStorage.new().get_item(AnalyticsEmitter.QUEUE_KEY)
	BrowserStorage.new().remove_item(AnalyticsEmitter.QUEUE_KEY)
	var parts: Array = _reporter(connection)
	var reporter: ExitReporter = parts[0]
	_open_session(connection)
	reporter.report_exit("page_closed")
	reporter.report_exit("user_exit")
	var batches: Array[Dictionary] = connection.of_type("events")
	assert_eq(batches.size(), 1)
	var event: Dictionary = batches[0]["events"][0]
	assert_eq(event["type"], "experience_exited")
	assert_eq(event["properties"]["reason"], "page_closed")
	assert_eq(event["properties"]["synthetic"], false)
	assert_eq(connection.of_type("bye").size(), 1)
	assert_eq(connection.of_type("bye")[0]["reason"], "page_closed")
	var storage: BrowserStorage = BrowserStorage.new()
	if saved.is_empty():
		storage.remove_item(AnalyticsEmitter.QUEUE_KEY)
	else:
		storage.set_item(AnalyticsEmitter.QUEUE_KEY, saved)


func test_nothing_is_reported_before_the_visit_begins() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var reporter: ExitReporter = ExitReporter.new()
	reporter.report_exit("page_closed")
	assert_eq(connection.sent.size(), 0)
