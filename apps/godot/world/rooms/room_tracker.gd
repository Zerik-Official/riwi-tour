## Follows the room the visitor is in and decides when the experience is completed.
##
## It knows nothing about the analytics: it emits signals and the scene connects them. Time in a room is measured with
## the active seconds given by [member active_seconds_provider], so idle and hidden time is not counted. The experience
## is completed once, either when the visitor has entered every required room or when the registration form was
## submitted; a visit that ends before that is an abandonment, which the exit event records with the last room.
class_name RoomTracker
extends Node

## Reason reported when the visitor entered every required room.
const REASON_ROOMS: String = "rooms_visited"
## Reason reported when the registration was submitted.
const REASON_REGISTRATION: String = "registration_submitted"

## Emitted when the visitor enters [param room_id] coming from [param from_room_id], empty when there was none.
signal room_entered(room_id: String, from_room_id: String)
## Emitted when the visitor leaves [param room_id] after [param seconds_in_room] seconds of active time.
signal room_exited(room_id: String, seconds_in_room: int)
## Emitted when the visitor changes room. [param room_id] is empty when the visitor is in no room.
signal room_changed(room_id: String)
## Emitted once, when the experience is completed.
signal completed(reason: String, active_seconds: int, rooms_visited: int)

## Function without arguments that returns the active seconds of the visit so far.
var active_seconds_provider: Callable = func() -> float: return 0.0

var _current: String = ""
var _entered_at: float = 0.0
var _required: Dictionary[String, bool] = {}
var _visited: Dictionary[String, bool] = {}
var _is_completed: bool = false

## Room the visitor is in, or an empty string.
var current_room: String:
	get:
		return _current

## Number of different rooms entered.
var rooms_visited: int:
	get:
		return _visited.size()

## Whether the experience was completed.
var is_completed: bool:
	get:
		return _is_completed


## Starts watching the zones of the scene. Call it once the scene is ready.
func start() -> void:
	for node: Node in get_tree().get_nodes_in_group(RoomZone.GROUP):
		watch(node as RoomZone)


## Watches the zones of [param model], a part of the world loaded after [method start].
func add_model(model: Node3D) -> void:
	for zone: Node in model.find_children("*", "Area3D", true, false):
		if zone is RoomZone:
			watch(zone as RoomZone)


## Watches [param zone]; its room counts as required when [member RoomZone.is_required] is set.
func watch(zone: RoomZone) -> void:
	if zone.is_required:
		_required[zone.room_id] = true
	zone.visitor_entered.connect(_on_entered)
	zone.visitor_exited.connect(_on_exited)


## Completes the experience because the registration form was submitted.
func notify_registration_submitted() -> void:
	_complete(REASON_REGISTRATION)


func _on_entered(zone: RoomZone) -> void:
	if zone.room_id == _current:
		return
	var from_room: String = _current
	if not from_room.is_empty():
		_report_exit()
	_current = zone.room_id
	_entered_at = _now()
	_visited[_current] = true
	room_entered.emit(_current, from_room)
	room_changed.emit(_current)
	if not _required.is_empty() and _all_required_visited():
		_complete(REASON_ROOMS)


func _on_exited(zone: RoomZone) -> void:
	if zone.room_id != _current:
		return
	_report_exit()
	_current = ""
	room_changed.emit("")


func _report_exit() -> void:
	room_exited.emit(_current, maxi(0, int(_now() - _entered_at)))


func _now() -> float:
	return float(active_seconds_provider.call())


func _all_required_visited() -> bool:
	for room: String in _required:
		if not _visited.has(room):
			return false
	return true


func _complete(reason: String) -> void:
	if _is_completed:
		return
	_is_completed = true
	completed.emit(reason, int(_now()), _visited.size())
