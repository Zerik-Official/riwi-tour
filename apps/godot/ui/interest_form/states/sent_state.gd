## The backend stored the registration. The form shows the confirmation and has already erased what was typed.
class_name SentState
extends State

const STATE_NAME: StringName = &"sent"

var _form: InterestForm


func _init(form: InterestForm) -> void:
	name = STATE_NAME
	_form = form


func enter() -> void:
	_form.show_sent()
