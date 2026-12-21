## The visitor walks around; the prompt is offered near a computer that is on and the interact action starts using it.
class_name RoamingState
extends State

const STATE_NAME: StringName = &"roaming"

var _focus: ComputerFocus


func _init(focus: ComputerFocus) -> void:
	name = STATE_NAME
	_focus = focus


func _ready() -> void:
	set_process_unhandled_input(false)


func enter() -> void:
	set_process_unhandled_input(true)
	_focus.refresh_prompt()


func exit() -> void:
	set_process_unhandled_input(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		_focus.request_use()
		get_viewport().set_input_as_handled()
