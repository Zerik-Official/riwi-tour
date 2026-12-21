## The camera glides back to the eyes of the visitor, who then gets the controls back.
class_name LeavingState
extends State

const STATE_NAME: StringName = &"leaving"

var _focus: ComputerFocus


func _init(focus: ComputerFocus) -> void:
	name = STATE_NAME
	_focus = focus


func enter() -> void:
	_focus.glide_to_visitor(_arrive)


func _arrive() -> void:
	_focus.end_use()
	transition_requested.emit(RoamingState.STATE_NAME)
