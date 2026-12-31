@tool
## Window of two glazed leaves that the visitor opens into the room, towards its [code]+Z[/code].
##
## The leaves are those of a [SwingDoor], but nobody walks through them, so they are not solid. Behind a [member blind] the window
## is only within reach while the cloth is rolled up, and closes when the cloth comes down.
class_name WindowCasement
extends SwingDoor

## Roller blind that hangs in front of the window, if any.
@export var blind: RollerBlind


func _ready() -> void:
	is_solid = false
	super()
	if blind != null and not Engine.is_editor_hint():
		blind.moved.connect(_on_blind_moved)


func action_name() -> StringName:
	if blind != null and not blind.is_open:
		return &""
	return &"window.close" if is_open else &"window.open"


func is_reachable_from(eye: Vector3) -> bool:
	return to_local(eye).z > 0.0


func _on_blind_moved(is_blind_open: bool) -> void:
	if not is_blind_open and is_open:
		interact()
