## Settings of the installed game, opened over the world with a button or with the back button of Android, so leaving them
## goes back at once. The graphics of [GraphicsPanel] change on the spot; another quality or the analytics permission go
## through the [Lobby], which loads the world again. The web page has its own controls, so there it does not exist.
class_name SettingsPanel
extends CanvasLayer

## Emitted before the world is left.
signal leaving
## Emitted when the visitor asks for the [DebugOverlay].
signal explore_requested

const _QUALITIES: Array[RenderQuality.Tier] = [
	RenderQuality.Tier.HIGH, RenderQuality.Tier.MEDIUM, RenderQuality.Tier.LOW,
]

@onready var _button: Button = $Button
@onready var _panel: Control = $Panel
@onready var _qualities: HBoxContainer = %Qualities
@onready var _reload: Button = %ReloadButton
@onready var _continue: Button = %ContinueButton

var _storage: BrowserStorage = BrowserStorage.new()
var _loaded_tier: RenderQuality.Tier
var _was_paused: bool = false


func _ready() -> void:
	if not OS.has_feature("installed"):
		queue_free()
		return
	UiTranslations.ensure_registered()
	_panel.visible = false
	_loaded_tier = RenderQuality.new(_storage).tier
	_list_qualities()
	_reload.visible = false
	_reload.pressed.connect(_load_again)
	_button.pressed.connect(_open)
	_continue.pressed.connect(_close)
	(%ExploreButton as Button).pressed.connect(_explore)
	(%LeaveButton as Button).pressed.connect(_leave)
	(%ExitButton as Button).pressed.connect(_quit)
	get_tree().quit_on_go_back = false


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or not is_node_ready():
		return
	if _panel.visible:
		_close()
	else:
		_open()


func _list_qualities() -> void:
	var group: ButtonGroup = ButtonGroup.new()
	for tier: RenderQuality.Tier in _QUALITIES:
		var button: Button = Button.new()
		button.theme_type_variation = &"ToggleButton"
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = tier == _loaded_tier
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.y = 40.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text = "lobby.quality.%s" % RenderQuality.name_of(tier)
		button.pressed.connect(_choose_quality.bind(tier))
		_qualities.add_child(button)


func _choose_quality(tier: RenderQuality.Tier) -> void:
	_storage.set_item(RenderQuality.QUALITY_KEY, RenderQuality.name_of(tier))
	_reload.visible = tier != _loaded_tier


func _open() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_button.visible = false
	_panel.visible = true


func _close() -> void:
	get_tree().paused = _was_paused
	_panel.visible = false
	_button.visible = true


func _explore() -> void:
	_close()
	explore_requested.emit()


func _load_again() -> void:
	_depart()
	get_tree().change_scene_to_file(Lobby.SCENE_PATH)
	Lobby.enters_at_once = true


func _leave() -> void:
	_depart()
	get_tree().change_scene_to_file(Lobby.SCENE_PATH)


func _quit() -> void:
	_depart()
	get_tree().quit()


func _depart() -> void:
	get_tree().paused = false
	leaving.emit()
	StartupWatch.finish()
	get_tree().quit_on_go_back = true
