@tool
## Panel of an [Elevator], used from its front, towards its [code]+Z[/code]: one on each floor and one in the cabin.
class_name ElevatorPanel
extends Interactable

## Where a panel is.
enum Place { GROUND_FLOOR, UPPER_FLOOR, CABIN }

const _CALLS: Dictionary[bool, StringName] = {true: &"elevator.send", false: &"elevator.send_down"}
const _RIDES: Dictionary[bool, StringName] = {true: &"elevator.go_up", false: &"elevator.go_down"}

## Elevator the panel moves.
@export var elevator: Elevator
## Where this panel is.
@export var place: Place = Place.GROUND_FLOOR


func action_name() -> StringName:
	if elevator == null or elevator.is_moving or elevator.is_occupied != (place == Place.CABIN):
		return &""
	if place == Place.CABIN:
		return _RIDES[elevator.is_below]
	var is_cabin_here: bool = elevator.is_below == (place == Place.GROUND_FLOOR)
	return _CALLS[elevator.is_below] if is_cabin_here else &"elevator.call"


func is_reachable_from(eye: Vector3) -> bool:
	var point: Vector3 = to_local(eye)
	return point.z > 0.0 and absf(point.y) < 2.0


func interact() -> void:
	elevator.move()
