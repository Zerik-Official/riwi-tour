## Hint shown near a computer: a key hint on desktop and a touch button on mobile, both in one button.
class_name InteractionPrompt
extends CanvasLayer

## Emitted when the visitor presses the prompt with the mouse or a finger.
signal activated

@onready var _button: Button = $Root/Button

var _has_touchscreen: bool = false


func _ready() -> void:
	UiTranslations.ensure_registered()
	_has_touchscreen = DisplayServer.is_touchscreen_available()
	visible = false
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(activated.emit)
	_apply_text()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_text()


## Shows or hides the prompt.
func set_shown(is_shown: bool) -> void:
	visible = is_shown


func _apply_text() -> void:
	_button.text = tr(&"computer.use") if _has_touchscreen else tr(&"computer.use_key")
