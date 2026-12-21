## The visitor declined the analytics, or there is no way to ask them. The experience runs without a persistent
## identity, without a session and without a backend connection.
class_name DeclinedState
extends State

const STATE_NAME: StringName = &"declined"


func _init() -> void:
	name = STATE_NAME
