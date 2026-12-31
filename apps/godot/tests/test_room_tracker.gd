@tool
extends McpTestSuite

var _tracker: RoomTracker = null
var _zones: Array[RoomZone] = []
var _seconds: float = 0.0
var _entered: Array[String] = []
var _exited: Array[String] = []
var _completions: Array[String] = []


func suite_name() -> String:
	return "room_tracker"


func setup() -> void:
	_seconds = 0.0
	_entered.clear()
	_exited.clear()
	_completions.clear()
	_tracker = RoomTracker.new()
	_tracker.active_seconds_provider = func() -> float: return _seconds
	_tracker.room_entered.connect(func(room: String, _from: String) -> void: _entered.append(room))
	_tracker.room_exited.connect(func(room: String, seconds: int) -> void: _exited.append("%s:%d" % [room, seconds]))
	_tracker.completed.connect(func(reason: String, _s: int, _r: int) -> void: _completions.append(reason))


func teardown() -> void:
	_tracker.free()
	for zone: RoomZone in _zones:
		zone.free()
	_zones.clear()


func _zone(room_id: String, required: bool = true) -> RoomZone:
	var zone: RoomZone = RoomZone.new()
	zone.room_id = room_id
	zone.is_required = required
	_zones.append(zone)
	_tracker.watch(zone)
	return zone


func _enter(zone: RoomZone) -> void:
	zone.visitor_entered.emit(zone)


func _leave(zone: RoomZone) -> void:
	zone.visitor_exited.emit(zone)


func test_the_time_in_a_room_counts_active_seconds() -> void:
	var zone: RoomZone = _zone("sala-1", false)
	_seconds = 10.0
	_enter(zone)
	_seconds = 47.9
	_leave(zone)
	assert_eq(_entered, ["sala-1"])
	assert_eq(_exited, ["sala-1:37"])
	assert_eq(_tracker.current_room, "")


func test_moving_between_rooms_closes_the_previous_one() -> void:
	var first: RoomZone = _zone("sala-1", false)
	var second: RoomZone = _zone("sala-2", false)
	_enter(first)
	_seconds = 5.0
	_enter(second)
	assert_eq(_exited, ["sala-1:5"])
	assert_eq(_tracker.current_room, "sala-2")
	_leave(first)
	assert_eq(_tracker.current_room, "sala-2", "leaving a room the visitor is no longer in changes nothing")


func test_the_experience_is_completed_once_every_required_room_was_entered() -> void:
	var first: RoomZone = _zone("sala-1")
	var second: RoomZone = _zone("sala-2")
	_zone("patio", false)
	_enter(first)
	assert_eq(_completions.size(), 0)
	_enter(second)
	assert_eq(_completions, [RoomTracker.REASON_ROOMS])
	_leave(second)
	_enter(first)
	_enter(second)
	assert_eq(_completions.size(), 1, "completed only once")


func test_submitting_the_registration_completes_the_experience_once() -> void:
	_zone("sala-1")
	_tracker.notify_registration_submitted()
	_tracker.notify_registration_submitted()
	assert_eq(_completions, [RoomTracker.REASON_REGISTRATION])
	assert_true(_tracker.is_completed)


func test_without_required_rooms_only_the_registration_completes() -> void:
	var zone: RoomZone = _zone("patio", false)
	_enter(zone)
	assert_eq(_completions.size(), 0)
	assert_eq(_tracker.rooms_visited, 1)


func test_the_rooms_of_a_model_loaded_later_are_watched() -> void:
	var model: Node3D = Node3D.new()
	var zone: RoomZone = RoomZone.new()
	zone.room_id = "be-labs"
	zone.is_required = false
	model.add_child(zone)
	_tracker.add_model(model)
	_enter(zone)
	assert_eq(_entered, ["be-labs"])
	model.free()
