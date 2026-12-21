## The registration did not arrive for a reason that may pass, so everything typed is kept and the visitor can retry.
class_name FailedState
extends State

const STATE_NAME: StringName = &"failed"

var _form: InterestForm


func _init(form: InterestForm) -> void:
	name = STATE_NAME
	_form = form


func enter() -> void:
	var result: RegistrationResult = _form.take_pending_result()
	if result == null:
		transition_requested.emit(EditingState.STATE_NAME)
		return
	_form.show_failed(result)
