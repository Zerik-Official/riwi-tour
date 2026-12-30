## Hint of what the visitor can do here, in one button: the key to press on desktop, what it does and its icon. On mobile
## the key is left out and the button is touched.
## It offers to use a computer until [method set_action] says otherwise.
class_name InteractionPrompt
extends CanvasLayer

## Emitted when the visitor presses the prompt with the mouse or a finger.
signal activated

const _ICON_PATH: String = "res://ui/theme/textures/icon_%s.png"
const _PADDING: Vector2 = Vector2(44.0, 22.0)
const _BOTTOM: float = 88.0
const _HEIGHT: float = 62.0
## Part of the width of an upright phone that the joystick and the jump button take at the bottom.
const _CONTROLS_RATIO: float = 0.38

@onready var _root: Control = $Root
@onready var _anchor: CenterContainer = $Root/Anchor
@onready var _button: Button = $Root/Anchor/Button
@onready var _content: HBoxContainer = $Root/Anchor/Button/Content
@onready var _key: Label = $Root/Anchor/Button/Content/Key
@onready var _text: Label = $Root/Anchor/Button/Content/Text
@onready var _icon: TextureRect = $Root/Anchor/Button/Content/Icon

var _action: StringName = &"computer.use"


func _ready() -> void:
	UiTranslations.ensure_registered()
	_key.visible = not DisplayServer.is_touchscreen_available()
	_content.minimum_size_changed.connect(_fit)
	if DisplayServer.is_touchscreen_available():
		_root.resized.connect(_clear_controls)
		_clear_controls()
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


## Names the action on offer by its key in [UiTranslations], such as [code]door.open[/code]. What comes before the dot
## names its icon.
func set_action(action: StringName) -> void:
	if action == _action:
		return
	_action = action
	if is_node_ready():
		_apply_text()


func _apply_text() -> void:
	_text.text = tr(_action)
	var icon: String = _ICON_PATH % String(_action).get_slice(".", 0)
	_icon.visible = ResourceLoader.exists(icon)
	if _icon.visible:
		_icon.texture = load(icon)
	_fit()


## Lifts the button over the joystick and the jump button on an upright phone, where they leave no room between them.
func _clear_controls() -> void:
	var lift: float = _root.size.x * _CONTROLS_RATIO if _root.size.y > _root.size.x else _BOTTOM
	_anchor.offset_top = -lift - _HEIGHT
	_anchor.offset_bottom = -lift


func _fit() -> void:
	_button.custom_minimum_size = _content.get_combined_minimum_size() + _PADDING
