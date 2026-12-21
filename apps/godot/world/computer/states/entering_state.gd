## The camera glides to the screen while the visitor is frozen.
class_name EnteringState
extends State

const STATE_NAME: StringName = &"entering"

var _focus: ComputerFocus


func _init(focus: ComputerFocus) -> void:
	name = STATE_NAME
	_focus = focus


func enter() -> void:
	_focus.begin_use()
	_focus.glide_to_screen(func() -> void: transition_requested.emit(UsingState.STATE_NAME))
