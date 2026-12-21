## Full-screen prompt shown when the visitor must choose between resuming the saved progress and starting over.
class_name ResumePrompt
extends CanvasLayer

## Emitted when the visitor chooses to continue from the saved progress.
signal resume_chosen
## Emitted when the visitor chooses to start again from the respawn point.
signal restart_chosen

@onready var _title_label: Label = $Root/Center/Panel/Margin/Content/Title
@onready var _choice_box: VBoxContainer = $Root/Center/Panel/Margin/Content/ChoiceBox
@onready var _message_label: Label = $Root/Center/Panel/Margin/Content/ChoiceBox/MessageLabel
@onready var _resume_button: Button = $Root/Center/Panel/Margin/Content/ChoiceBox/ResumeButton
@onready var _restart_button: Button = $Root/Center/Panel/Margin/Content/ChoiceBox/RestartButton

var _can_resume: bool = true


func _ready() -> void:
	UiTranslations.ensure_registered()
	visible = false
	_resume_button.pressed.connect(resume_chosen.emit)
	_restart_button.pressed.connect(restart_chosen.emit)
	_apply_texts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()


## Shows the resume or restart choice. Continuing is offered only when [param can_resume] is [code]true[/code].
func show_choice(can_resume: bool) -> void:
	visible = true
	_choice_box.visible = true
	_can_resume = can_resume
	_apply_texts()
	_resume_button.visible = can_resume
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(_resume_button if can_resume else _restart_button).grab_focus()


## Hides the prompt.
func hide_prompt() -> void:
	visible = false


func _apply_texts() -> void:
	_title_label.text = tr(&"resume.title")
	_message_label.text = tr(&"resume.message" if _can_resume else &"resume.outdated")
	_resume_button.text = tr(&"resume.continue")
	_restart_button.text = tr(&"resume.restart")
