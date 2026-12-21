## Orchestrates the visitor progress: local persistence and the startup flow.
##
## The flow runs as a [StateMachine]: let the visitor resume or restart the progress saved in this browser,
## then track the visitor. The progress lives only in the browser storage and never leaves it.
class_name ExperienceSession
extends Node

## Emitted after a new snapshot of the visitor has been stored locally.
signal progress_captured(progress: VisitorProgress)
## Emitted when the visitor continues from the progress saved in this browser.
signal resumed(progress: VisitorProgress)
## Emitted when the visitor starts again after discarding the progress saved in this browser.
signal restarted
## Emitted when the experience reaches [code]choose[/code], where the visitor decides to resume, or [code]active[/code].
signal phase_changed(phase: String)

const _FALLBACK_VERSION: String = "0.0.0"

## Visitor whose position and view are tracked and restored.
@export var visitor: Visitor
## Analytics session whose decision tells whether the progress may be read and saved.
@export var analytics: AnalyticsSession
## Prompt used to ask whether to resume the saved progress.
@export var resume_prompt: ResumePrompt
## Seconds between progress samples.
@export_range(0.5, 30.0, 0.5, "suffix:s") var capture_interval: float = 2.0
## Minimum distance in meters for a move to be saved.
@export_range(0.0, 5.0, 0.01, "suffix:m") var distance_tolerance: float = 0.05
## Minimum yaw or camera pitch change in radians for a turn to be saved.
@export_range(0.0, 1.0, 0.001, "suffix:rad") var rotation_tolerance: float = 0.01

var _experience_version: String = _FALLBACK_VERSION
var _context: SessionContext
var _active_state: ActiveSessionState
var _phase: String = "loading"

## Where the startup is: [code]loading[/code] until the analytics are decided, [code]choose[/code] while the visitor
## decides, or [code]active[/code].
var phase: String:
	get:
		return _phase

## Unix time of the last local save, or zero when nothing was saved yet.
var last_saved_at: float:
	get:
		return _active_state.last_saved_at

## Room reported in the progress snapshots; empty while no room exists.
var current_room: String:
	get:
		return _context.current_room if _context != null else VisitorProgress.NO_ROOM


func _ready() -> void:
	var storage: BrowserStorage = BrowserStorage.new()
	var store: ProgressStore = ProgressStore.new(storage)
	_experience_version = str(ProjectSettings.get_setting("application/config/version", _FALLBACK_VERSION))

	_context = SessionContext.new(visitor, store, _experience_version)
	var context: SessionContext = _context
	_active_state = ActiveSessionState.new(context, capture_interval, distance_tolerance, rotation_tolerance)
	_active_state.progress_captured.connect(progress_captured.emit)
	var machine: StateMachine = StateMachine.new()
	machine.name = "StartupFlow"
	add_child(machine)
	machine.state_changed.connect(_on_state_changed)
	var choosing: ChoosingProgressState = ChoosingProgressState.new(context, resume_prompt)
	choosing.resume_decided.connect(resumed.emit)
	choosing.restart_decided.connect(restarted.emit)
	machine.add_state(WaitingForConsentState.new(context, analytics))
	machine.add_state(choosing)
	machine.add_state(_active_state)
	machine.start(WaitingForConsentState.STATE_NAME)


## Sets the room the visitor is in, which is saved with the progress. An empty string means no room.
func set_current_room(room_id: String) -> void:
	if _context != null:
		_context.current_room = room_id


func _on_state_changed(state_name: StringName) -> void:
	match state_name:
		WaitingForConsentState.STATE_NAME:
			_phase = "loading"
		ChoosingProgressState.STATE_NAME:
			_phase = "choose"
		_:
			_phase = "active"
	phase_changed.emit(_phase)
