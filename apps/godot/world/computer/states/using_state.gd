## The visitor looks at the screen with the menu open; Esc or the exit option leaves.
class_name UsingState
extends State

const STATE_NAME: StringName = &"using"

var _focus: ComputerFocus


func _init(focus: ComputerFocus) -> void:
	name = STATE_NAME
	_focus = focus


func _ready() -> void:
	set_process_unhandled_input(false)


func enter() -> void:
	set_process_unhandled_input(true)
	_focus.menu.open()


func exit() -> void:
	set_process_unhandled_input(false)
	_focus.menu.close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		transition_requested.emit(LeavingState.STATE_NAME)
		get_viewport().set_input_as_handled()
