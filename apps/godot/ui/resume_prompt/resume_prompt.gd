## Full-screen prompt shown when the visitor must choose between resuming the saved progress and starting over.
class_name ResumePrompt
extends CanvasLayer

## Emitted when the visitor chooses to continue from the saved progress.
signal resume_chosen
## Emitted when the visitor chooses to start again from the respawn point.
signal restart_chosen

const _RESUMABLE_MESSAGE: String = "Tienes un recorrido guardado. ¿Quieres continuar donde lo dejaste?"
const _OUTDATED_MESSAGE: String = "Tu recorrido guardado es de una versión anterior de la experiencia y ya no se puede continuar."

@onready var _choice_box: VBoxContainer = $Root/Center/Panel/Margin/Content/ChoiceBox
@onready var _message_label: Label = $Root/Center/Panel/Margin/Content/ChoiceBox/MessageLabel
@onready var _resume_button: Button = $Root/Center/Panel/Margin/Content/ChoiceBox/ResumeButton
@onready var _restart_button: Button = $Root/Center/Panel/Margin/Content/ChoiceBox/RestartButton


func _ready() -> void:
	visible = false
	_resume_button.pressed.connect(resume_chosen.emit)
	_restart_button.pressed.connect(restart_chosen.emit)


## Shows the resume or restart choice. Continuing is offered only when [param can_resume] is [code]true[/code].
func show_choice(can_resume: bool) -> void:
	visible = true
	_choice_box.visible = true
	_message_label.text = _RESUMABLE_MESSAGE if can_resume else _OUTDATED_MESSAGE
	_resume_button.visible = can_resume
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(_resume_button if can_resume else _restart_button).grab_focus()


## Hides the prompt.
func hide_prompt() -> void:
	visible = false
