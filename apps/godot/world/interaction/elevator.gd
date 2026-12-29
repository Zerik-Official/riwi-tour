@tool
## Goods lift of the campus: a platform behind a glass tower, called and sent up from its panel, see [ElevatorPanel].
##
## The [code]Cabin[/code] of the child [code]Model[/code] rests at the origin on the ground floor and rises
## [member travel] metres to the upper one. The door only opens while the cabin waits below, closes on its own before the
## cabin leaves and nothing moves with somebody inside: the upper floor cannot be visited yet.
class_name Elevator
extends Node3D

const _FLOOR_NAMES: Dictionary[bool, String] = {true: "1", false: "2"}

## Emitted when the cabin starts to move.
signal departed
## Emitted when the cabin stops on a floor.
signal arrived(is_below: bool)

## Height between both floors.
@export_range(1.0, 10.0, 0.01, "suffix:m") var travel: float = 4.45:
	set(value):
		travel = value
		if is_node_ready():
			_pose()
## Whether the cabin waits on the ground floor when the scene loads.
@export var starts_below: bool = false:
	set(value):
		starts_below = value
		_is_below = value
		if is_node_ready():
			_pose()
## Time the cabin takes from one floor to the other.
@export_range(0.1, 20.0, 0.1, "suffix:s") var travel_seconds: float = 6.0

var _is_below: bool = false
var _is_moving: bool = false

@onready var _cabin: Node3D = $Model/Cabin
@onready var _door: SwingDoor = $Door
@onready var _cabin_area: Area3D = $CabinArea
@onready var _display: Label3D = $Panel/Display

## Whether the cabin is on the ground floor or on its way to it.
var is_below: bool:
	get:
		return _is_below

## Whether the panel answers now.
var can_move: bool:
	get:
		return not _is_moving and not _is_occupied()


func _ready() -> void:
	_pose()


## Brings the cabin down, or closes the door and sends it up.
func move() -> void:
	if not can_move:
		return
	_is_moving = true
	if _door.is_open:
		_door.interact()
		_door.is_locked = true
		await _door.settled
		if _is_occupied():
			_is_moving = false
			_pose()
			return
	_door.is_locked = true
	_is_below = not _is_below
	departed.emit()
	var tween: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_cabin, ^"position:y", _resting_height(), travel_seconds)
	tween.finished.connect(_arrive)


func _arrive() -> void:
	_is_moving = false
	_pose()
	arrived.emit(_is_below)


func _is_occupied() -> bool:
	return _cabin_area.get_overlapping_bodies().any(func(body: Node3D) -> bool: return body is Visitor)


func _pose() -> void:
	_cabin.position.y = _resting_height()
	_door.is_locked = not _is_below
	_display.text = _FLOOR_NAMES[_is_below]


func _resting_height() -> float:
	return 0.0 if _is_below else travel
