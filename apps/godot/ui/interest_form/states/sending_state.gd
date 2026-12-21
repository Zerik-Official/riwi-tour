## The registration is on its way to the backend.
class_name SendingState
extends State

const STATE_NAME: StringName = &"sending"

var _form: InterestForm


func _init(form: InterestForm) -> void:
	name = STATE_NAME
	_form = form


func enter() -> void:
	_form.begin_send()
