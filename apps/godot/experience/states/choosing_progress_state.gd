## Freezes the visitor and asks whether to resume or restart when progress is saved in this browser; otherwise
## starts at the respawn point. Progress saved by a different experience version can only be restarted.
class_name ChoosingProgressState
extends State

## Emitted when the visitor chooses to continue from [param progress].
signal resume_decided(progress: VisitorProgress)
## Emitted when the visitor chooses to start again and discard the saved progress.
signal restart_decided

const STATE_NAME: StringName = &"choosing"

var _context: SessionContext
var _prompt: ResumePrompt


func _init(context: SessionContext, prompt: ResumePrompt) -> void:
	name = STATE_NAME
	_context = context
	_prompt = prompt


func enter() -> void:
	_context.visitor.process_mode = Node.PROCESS_MODE_DISABLED
	var candidate: VisitorProgress = _context.local_progress
	if candidate == null:
		_start_with(null)
		return
	_prompt.resume_chosen.connect(_on_resume_chosen)
	_prompt.restart_chosen.connect(_on_restart_chosen)
	_prompt.show_choice(candidate.experience_version == _context.experience_version)


func exit() -> void:
	if _prompt.resume_chosen.is_connected(_on_resume_chosen):
		_prompt.resume_chosen.disconnect(_on_resume_chosen)
	if _prompt.restart_chosen.is_connected(_on_restart_chosen):
		_prompt.restart_chosen.disconnect(_on_restart_chosen)


func _on_resume_chosen() -> void:
	print("[Experience] visitor chose to resume")
	resume_decided.emit(_context.local_progress)
	_start_with(_context.local_progress)


func _on_restart_chosen() -> void:
	_context.progress_store.clear()
	print("[Experience] visitor chose to restart")
	restart_decided.emit()
	_start_with(null)


func _start_with(progress: VisitorProgress) -> void:
	_context.start_progress = progress
	_prompt.hide_prompt()
	transition_requested.emit(ActiveSessionState.STATE_NAME)
