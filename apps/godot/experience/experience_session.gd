## Orchestrates the visitor session: identity, local persistence and the startup flow.
##
## The flow runs as a [StateMachine]: let the visitor resume or restart the progress saved in this browser,
## then track the visitor. The progress lives only in the browser storage and never leaves it.
class_name ExperienceSession
extends Node

## Emitted after a new snapshot of the visitor has been stored locally.
signal progress_captured(progress: VisitorProgress)

const _FALLBACK_VERSION: String = "0.0.0"

## Visitor whose position and view are tracked and restored.
@export var visitor: Visitor
## Prompt used to ask whether to resume the saved progress.
@export var resume_prompt: ResumePrompt
## Seconds between progress samples.
@export_range(0.5, 30.0, 0.5, "suffix:s") var capture_interval: float = 2.0
## Minimum distance in meters for a move to be saved.
@export_range(0.0, 5.0, 0.01, "suffix:m") var distance_tolerance: float = 0.05
## Minimum yaw or camera pitch change in radians for a turn to be saved.
@export_range(0.0, 1.0, 0.001, "suffix:rad") var rotation_tolerance: float = 0.01

var _identity: VisitorIdentity
var _experience_version: String = _FALLBACK_VERSION
var _active_state: ActiveSessionState

## UUID of the current visitor.
var visitor_uuid: String:
	get:
		return _identity.uuid

## Unix time of the last local save, or zero when nothing was saved yet.
var last_saved_at: float:
	get:
		return _active_state.last_saved_at

## Room reported in the progress snapshots; empty while no room exists.
var current_room: String:
	get:
		return VisitorProgress.NO_ROOM


func _ready() -> void:
	var storage: BrowserStorage = BrowserStorage.new()
	var store: ProgressStore = ProgressStore.new(storage)
	_identity = VisitorIdentity.load_or_create(storage)
	if _identity.is_new:
		store.clear()
	_experience_version = str(ProjectSettings.get_setting("application/config/version", _FALLBACK_VERSION))
	print("[Experience] visitor uuid=%s (%s)" % [_identity.uuid, "new" if _identity.is_new else "returning"])

	var context: SessionContext = SessionContext.new(visitor, store, _experience_version, store.load_progress())
	_active_state = ActiveSessionState.new(context, capture_interval, distance_tolerance, rotation_tolerance)
	_active_state.progress_captured.connect(progress_captured.emit)
	var machine: StateMachine = StateMachine.new()
	machine.name = "StartupFlow"
	add_child(machine)
	machine.add_state(ChoosingProgressState.new(context, resume_prompt))
	machine.add_state(_active_state)
	machine.start(ChoosingProgressState.STATE_NAME)
