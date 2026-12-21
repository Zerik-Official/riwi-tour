## Menu that the screen of a computer shows while the visitor uses it.
class_name ComputerMenu
extends CanvasLayer

## Emitted when the visitor chooses the registration form.
signal registration_requested
## Emitted when the visitor chooses to leave the computer.
signal exit_requested

@onready var _title: Label = $Root/Panel/Margin/Content/Title
@onready var _registration_button: Button = $Root/Panel/Margin/Content/RegistrationButton
@onready var _exit_button: Button = $Root/Panel/Margin/Content/ExitButton

var _registration_available: bool = false

## Whether the registration option is offered.
var registration_available: bool:
	get:
		return _registration_available
	set(value):
		_registration_available = value
		if is_node_ready():
			_registration_button.visible = value


func _ready() -> void:
	UiTranslations.ensure_registered()
	visible = false
	_registration_button.visible = _registration_available
	_registration_button.pressed.connect(registration_requested.emit)
	_exit_button.pressed.connect(exit_requested.emit)
	_apply_texts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()


## Shows the menu and gives the focus to its first option.
func open() -> void:
	visible = true
	(_registration_button if _registration_available else _exit_button).grab_focus()


## Hides the menu.
func close() -> void:
	visible = false


func _apply_texts() -> void:
	_title.text = tr(&"computer.title")
	_registration_button.text = tr(&"computer.registration")
	_exit_button.text = tr(&"computer.exit")
