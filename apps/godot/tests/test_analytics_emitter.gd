@tool
extends McpTestSuite

const _STARTED: Dictionary = {
	"is_new_visitor": true, "load_ms": 1200, "platform": "web", "device_class": "desktop",
}

var _now: Array[float] = [1000.0]
var _storage: BrowserStorage
var _saved_queue: String = ""


class FakeConnection:
	extends BackendConnection

	var sent: Array[Dictionary] = []

	func send_message(message: Dictionary) -> bool:
		sent.append(message)
		return true

	func go(new_status: BackendConnection.Status) -> void:
		_status = new_status
		status_changed.emit(new_status)


func suite_name() -> String:
	return "analytics_emitter"


func suite_setup(_ctx: Dictionary) -> void:
	_storage = BrowserStorage.new()
	_saved_queue = _storage.get_item(AnalyticsEmitter.QUEUE_KEY)


func suite_teardown() -> void:
	_restore_queue()


func setup() -> void:
	_now[0] = 1000.0
	_storage.remove_item(AnalyticsEmitter.QUEUE_KEY)


func _restore_queue() -> void:
	if _saved_queue.is_empty():
		_storage.remove_item(AnalyticsEmitter.QUEUE_KEY)
	else:
		_storage.set_item(AnalyticsEmitter.QUEUE_KEY, _saved_queue)


func _clock() -> ServerClock:
	return ServerClock.new(func() -> float: return _now[0])


func _emitter(connection: FakeConnection, enabled: bool = true) -> AnalyticsEmitter:
	var emitter: AnalyticsEmitter = AnalyticsEmitter.new()
	emitter.setup(connection, _storage, _clock())
	emitter.start(enabled)
	return emitter


func _open_session(connection: FakeConnection, server_time: float = 1000.0) -> void:
	connection.go(BackendConnection.Status.CONNECTED)
	connection.message_received.emit({"type": "session", "server_time": server_time})


func _tick(emitter: AnalyticsEmitter, seconds: float) -> void:
	_now[0] += seconds
	emitter._process(seconds)


func _events_of(connection: FakeConnection, index: int) -> Array:
	return connection.sent[index]["events"]


func test_catalog_accepts_only_listed_types_and_properties() -> void:
	assert_eq(EventCatalog.validate("experience_started", _STARTED), "")
	assert_false(EventCatalog.validate("page_viewed", {}).is_empty())
	var extra: Dictionary = _STARTED.duplicate()
	extra["email"] = "a@b.c"
	assert_false(EventCatalog.validate("experience_started", extra).is_empty())
	var missing: Dictionary = _STARTED.duplicate()
	missing.erase("load_ms")
	assert_false(EventCatalog.validate("experience_started", missing).is_empty())
	var wrong: Dictionary = _STARTED.duplicate()
	wrong["load_ms"] = "slow"
	assert_false(EventCatalog.validate("experience_started", wrong).is_empty())


func test_queue_caps_its_size_and_counts_what_it_drops() -> void:
	var queue: EventQueue = EventQueue.new(_storage, "riwi_test_queue", "event_id", 3, 100.0)
	for i: int in 5:
		queue.push({"event_id": str(i), "occurred_at": 10.0}, 10.0)
	assert_eq(queue.size, 3)
	assert_eq(queue.dropped_count, 2)
	assert_eq(queue.peek(10)[0]["event_id"], "2")


func test_queue_drops_expired_items_oldest_first() -> void:
	var queue: EventQueue = EventQueue.new(_storage, "riwi_test_queue", "event_id", 10, 100.0)
	queue.push({"event_id": "old", "occurred_at": 0.0}, 0.0)
	queue.push({"event_id": "new", "occurred_at": 150.0}, 150.0)
	assert_eq(queue.size, 1)
	assert_eq(queue.dropped_count, 1)


func test_queue_survives_a_reload() -> void:
	var first: EventQueue = EventQueue.new(_storage, "riwi_test_queue", "event_id", 10, 100.0)
	first.push({"event_id": "a", "occurred_at": 50.0}, 50.0)
	first.push({"event_id": "b", "occurred_at": 60.0}, 60.0)
	first.persist()
	var second: EventQueue = EventQueue.new(_storage, "riwi_test_queue", "event_id", 10, 100.0)
	second.load_persisted(70.0)
	assert_eq(second.size, 2)
	assert_eq(second.peek(1)[0]["event_id"], "a")
	second.load_persisted(200.0)
	assert_eq(second.size, 0)
	second.persist()
	assert_eq(_storage.get_item("riwi_test_queue"), "")


func test_queue_removes_acknowledged_items_and_skips_in_flight() -> void:
	var queue: EventQueue = EventQueue.new(_storage, "riwi_test_queue", "event_id", 10, 100.0)
	for id: String in ["a", "b", "c"]:
		queue.push({"event_id": id, "occurred_at": 10.0}, 10.0)
	assert_eq(queue.peek(10, {"a": true}).size(), 2)
	assert_eq(queue.remove(["a", "c"]), 2)
	assert_eq(queue.peek(10)[0]["event_id"], "b")


func test_disabled_emitter_queues_and_sends_nothing() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection, false)
	assert_false(emitter.emit("experience_started", _STARTED))
	_open_session(connection)
	_tick(emitter, 5.0)
	assert_eq(emitter.queue_size, 0)
	assert_eq(connection.sent.size(), 0)


func test_invalid_events_are_not_queued() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	expect_script_error_containing("rejected event")
	assert_false(emitter.emit("experience_started", {"is_new_visitor": true}))
	assert_eq(emitter.queue_size, 0)


func test_events_wait_for_the_batch_interval() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	_open_session(connection)
	emitter.emit("experience_started", _STARTED)
	_tick(emitter, 0.5)
	assert_eq(connection.sent.size(), 0)
	_tick(emitter, 2.0)
	assert_eq(connection.sent.size(), 1)
	assert_eq(_events_of(connection, 0).size(), 1)
	assert_eq(connection.sent[0]["type"], "events")
	assert_has_key(_events_of(connection, 0)[0], "event_id")


func test_twenty_waiting_events_are_sent_at_once() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	_open_session(connection)
	for i: int in 20:
		emitter.emit("room_exited", {"room_id": "lobby", "seconds_in_room": i})
	_tick(emitter, 0.01)
	assert_eq(connection.sent.size(), 1)
	assert_eq(_events_of(connection, 0).size(), 20)


func test_exit_events_are_sent_immediately() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	_open_session(connection)
	_tick(emitter, 5.0)
	emitter.emit("experience_exited", {"reason": "user_exit", "active_seconds": 30, "last_room_id": "", "synthetic": false})
	_tick(emitter, 0.01)
	assert_eq(connection.sent.size(), 1)


func test_nothing_is_sent_before_the_session_answer() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	connection.go(BackendConnection.Status.CONNECTED)
	emitter.emit("experience_started", _STARTED)
	_tick(emitter, 5.0)
	assert_eq(connection.sent.size(), 0)
	connection.message_received.emit({"type": "session", "server_time": 1005.0})
	_tick(emitter, 0.01)
	assert_eq(connection.sent.size(), 1)


func test_events_leave_the_queue_only_when_acknowledged() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	_open_session(connection)
	emitter.emit("experience_started", _STARTED)
	emitter.emit("experience_restarted", {"had_progress": true})
	_tick(emitter, 2.5)
	var ids: Array = _events_of(connection, 0).map(func(event: Dictionary) -> String: return event["event_id"])
	assert_eq(emitter.queue_size, 2)
	_tick(emitter, 3.0)
	assert_eq(connection.sent.size(), 1, "an event in flight is not sent twice")
	connection.message_received.emit({"type": "events_ack", "accepted": [ids[0]], "rejected": [{"event_id": ids[1], "code": "invalid_property"}]})
	assert_eq(emitter.queue_size, 0)
	assert_eq(emitter.accepted_count, 1)
	assert_eq(emitter.rejected_count, 1)


func test_unacknowledged_events_are_sent_again_after_reconnecting() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	_open_session(connection)
	emitter.emit("experience_started", _STARTED)
	_tick(emitter, 2.5)
	var first_id: String = _events_of(connection, 0)[0]["event_id"]
	connection.go(BackendConnection.Status.RETRYING)
	_tick(emitter, 3.0)
	assert_eq(connection.sent.size(), 1)
	_open_session(connection)
	_tick(emitter, 2.5)
	assert_eq(connection.sent.size(), 2)
	assert_eq(_events_of(connection, 1)[0]["event_id"], first_id)


func test_queue_is_restored_after_a_reload_and_flushed_in_order() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	emitter.emit("experience_started", _STARTED)
	emitter.emit("experience_restarted", {"had_progress": true})
	emitter.persist_now()
	var order: Array = emitter._queue.peek(10).map(func(event: Dictionary) -> String: return event["event_id"])
	var reloaded_connection: FakeConnection = FakeConnection.new()
	var reloaded: AnalyticsEmitter = _emitter(reloaded_connection)
	assert_eq(reloaded.queue_size, 2)
	_open_session(reloaded_connection)
	_tick(reloaded, 2.5)
	var sent_ids: Array = _events_of(reloaded_connection, 0).map(func(event: Dictionary) -> String: return event["event_id"])
	assert_eq(sent_ids, order)


func test_rate_limit_error_pauses_sending() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	_open_session(connection)
	connection.message_received.emit({"type": "error", "code": "rate_limited", "retry_after_seconds": 10})
	emitter.emit("experience_started", _STARTED)
	_tick(emitter, 5.0)
	assert_eq(connection.sent.size(), 0)
	_tick(emitter, 6.0)
	assert_eq(connection.sent.size(), 1)
	assert_eq(emitter.queue_size, 1)


func test_server_time_corrects_a_wrong_device_clock() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	_open_session(connection, 1600.0)
	emitter.emit("experience_started", _STARTED)
	_tick(emitter, 2.5)
	assert_true(absf(float(_events_of(connection, 0)[0]["occurred_at"]) - 1600.0) < 0.01)


func test_low_priority_events_are_dropped_over_the_rate_limit_but_exits_are_not() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	for i: int in 80:
		emitter.emit("room_exited", {"room_id": "lobby", "seconds_in_room": i})
	assert_eq(emitter.queue_size, 50)
	assert_eq(emitter.dropped_count, 30)
	assert_true(emitter.emit("experience_exited", {"reason": "user_exit", "active_seconds": 1, "last_room_id": "", "synthetic": false}))
	assert_eq(emitter.queue_size, 51)


func test_a_full_queue_keeps_the_newest_200_events() -> void:
	var connection: FakeConnection = FakeConnection.new()
	var emitter: AnalyticsEmitter = _emitter(connection)
	for i: int in 260:
		emitter._tokens = 10.0
		emitter.emit("room_exited", {"room_id": "lobby", "seconds_in_room": i})
	assert_eq(emitter.queue_size, 200)
	assert_eq(emitter.dropped_count, 60)
