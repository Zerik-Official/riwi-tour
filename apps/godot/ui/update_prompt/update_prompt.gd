## Full-screen prompt that offers a newer version of the installed game and shows how its download goes. The experience
## is paused while it is open.
class_name UpdatePrompt
extends CanvasLayer

## Emitted when the visitor chooses to update, also after a failure.
signal update_chosen
## Emitted when the visitor chooses to download the new version from its web page.
signal page_requested

@onready var _title: Label = $Root/Center/Panel/Margin/Content/Title
@onready var _message: Label = $Root/Center/Panel/Margin/Content/Message
@onready var _progress: ProgressBar = $Root/Center/Panel/Margin/Content/Progress
@onready var _update_button: Button = $Root/Center/Panel/Margin/Content/UpdateButton
@onready var _page_button: Button = $Root/Center/Panel/Margin/Content/PageButton
@onready var _later_button: Button = $Root/Center/Panel/Margin/Content/LaterButton


func _ready() -> void:
	UiTranslations.ensure_registered()
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_update_button.pressed.connect(_on_update_pressed)
	_page_button.pressed.connect(page_requested.emit)
	_later_button.pressed.connect(_close)


## Offers the version [param version]. Without [param can_install] the game cannot replace itself, and the prompt only
## leads to the download.
func show_offer(version: String, can_install: bool) -> void:
	_open(tr(&"update.message" if can_install else &"update.message_manual") % version, true)
	_update_button.text = tr(&"update.now")
	_update_button.visible = can_install
	_page_button.visible = not can_install
	if not can_install:
		_page_button.text = tr(&"update.download")


## Shows that the download is at [param ratio], from 0 to 1.
func show_progress(ratio: float) -> void:
	_progress.value = ratio


## Tells that the update could not be installed and offers to try again or to download it by hand.
func show_failure() -> void:
	_open(tr(&"update.failed"), true)
	_update_button.text = tr(&"update.retry")
	_page_button.visible = true


func _on_update_pressed() -> void:
	_open(tr(&"update.downloading"), false)
	_page_button.visible = false
	_progress.value = 0.0
	update_chosen.emit()


func _open(message: String, can_choose: bool) -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_title.text = tr(&"update.title")
	_message.text = message
	_page_button.text = tr(&"update.page")
	_later_button.text = tr(&"update.later")
	_progress.visible = not can_choose
	_update_button.visible = can_choose
	_later_button.visible = can_choose
	if can_choose:
		_update_button.grab_focus()


func _close() -> void:
	visible = false
	get_tree().paused = false
