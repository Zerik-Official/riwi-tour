@tool
## Call panel of an [Elevator], used from its front, towards its [code]+Z[/code].
class_name ElevatorPanel
extends Interactable

## Elevator the panel calls.
@export var elevator: Elevator


func action_name() -> StringName:
	if elevator == null or not elevator.can_move:
		return &""
	return &"elevator.send" if elevator.is_below else &"elevator.call"


func is_reachable_from(eye: Vector3) -> bool:
	return to_local(eye).z > 0.0


func interact() -> void:
	elevator.move()
