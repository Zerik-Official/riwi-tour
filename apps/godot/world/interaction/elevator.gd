@tool
## Goods lift of the campus: a platform behind a glass tower on each floor, used from its panels, see [ElevatorPanel].
##
## The [code]Cabin[/code] of the child [code]Model[/code] rests at the origin on the ground floor and rises
## [member travel] metres to the upper one. The [code]Platform[/code] is the solid cabin: it carries the visitor. The door
## of a floor only opens while the cabin waits there, and closes on its own before the cabin leaves. The panels outside do
## nothing with somebody inside, who decides from the panel of the cabin.
class_name Elevator
extends Node3D

const _FLOOR_NAMES: Dictionary[bool, String] = {true: "1", false: "2"}

## Emitted when the cabin starts to move.
signal departed
## Emitted when the cabin stops on a floor.
signal arrived(is_below: bool)

## Height between both floors.
@export_range(1.0, 10.0, 0.01, "suffix:m") var travel: float = 5.0:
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
@onready var _platform: AnimatableBody3D = $Platform
@onready var _upper_floor: Node3D = $UpperFloor
@onready var _door: SwingDoor = $Door
@onready var _upper_door: SwingDoor = $UpperFloor/Door
@onready var _cabin_area: Area3D = $Platform/CabinArea
@onready var _displays: Array[Label3D] = [$Panel/Display, $UpperFloor/Panel/Display, $Platform/Panel/Display]

## Whether the cabin is on the ground floor or on its way to it.
var is_below: bool:
	get:
		return _is_below

## Whether the cabin is on its way between the floors.
var is_moving: bool:
	get:
		return _is_moving

## Whether the visitor is in the cabin.
var is_occupied: bool:
	get:
		return _cabin_area.get_overlapping_bodies().any(func(body: Node3D) -> bool: return body is Visitor)


func _ready() -> void:
	_pose()


## Closes the door and takes the cabin to the other floor.
func move() -> void:
	if _is_moving:
		return
	_is_moving = true
	var was_occupied: bool = is_occupied
	var door: SwingDoor = _door if _is_below else _upper_door
	if door.is_open:
		door.interact()
		door.is_locked = true
		await door.settled
		if is_occupied != was_occupied:
			_is_moving = false
			_pose()
			return
	door.is_locked = true
	_is_below = not _is_below
	departed.emit()
	var tween: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(_lift, _cabin.position.y, _resting_height(), travel_seconds)
	tween.finished.connect(_arrive)


func _arrive() -> void:
	_is_moving = false
	_pose()
	arrived.emit(_is_below)


func _pose() -> void:
	_upper_floor.position.y = travel
	_lift(_resting_height())
	_door.is_locked = not _is_below
	_upper_door.is_locked = _is_below
	for display: Label3D in _displays:
		display.text = _FLOOR_NAMES[_is_below]


func _lift(height: float) -> void:
	_cabin.position.y = height
	_platform.position.y = height


func _resting_height() -> float:
	return 0.0 if _is_below else travel
