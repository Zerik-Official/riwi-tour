## The visitor fills in the form, possibly after the backend rejected some fields.
class_name EditingState
extends State

const STATE_NAME: StringName = &"editing"

var _form: InterestForm


func _init(form: InterestForm) -> void:
	name = STATE_NAME
	_form = form


func enter() -> void:
	_form.show_editing()
