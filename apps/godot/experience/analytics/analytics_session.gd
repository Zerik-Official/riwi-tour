## Identity and backend channel of the visit, which exist only after the visitor accepts the analytics.
##
## Runs as a [StateMachine]: wait for the consent, then track or stay anonymous. The decision is taken once per page
## load. The node keeps working while the experience is collapsed, so the connection is not lost.
class_name AnalyticsSession
extends Node

const _FALLBACK_VERSION: String = "0.0.0"

## What the visitor decided about the analytics.
enum Decision { PENDING, GRANTED, DECLINED }

## Emitted once, when the analytics consent is decided: [param granted] is [code]true[/code] when the visitor accepted.
signal decided(granted: bool)

## Channel with the page that embeds the game.
@export var bridge: PageBridge

var _context: AnalyticsContext
var _heartbeat: HeartbeatSender
var _exit_reporter: ExitReporter
var _machine: StateMachine
var _decision: Decision = Decision.PENDING

## What the visitor decided; [constant Decision.PENDING] until the page answers.
var decision: Decision:
	get:
		return _decision

## UUID of the visitor, empty while the analytics consent is not granted.
var visitor_uuid: String:
	get:
		return "" if _context.identity == null else _context.identity.uuid

## UUID of this visit, empty while the analytics consent is not granted.
var session_id: String:
	get:
		return _context.session_id

## Name of the running state: [code]awaiting_consent[/code], [code]tracking[/code] or [code]declined[/code].
var state_name: StringName:
	get:
		return _machine.current_state_name

## Seconds of play counted in this visit.
var active_seconds: float:
	get:
		return _heartbeat.total_active_seconds

## Seconds since the visit started.
var wall_seconds: float:
	get:
		return _heartbeat.wall_seconds

## State of the visitor: [code]active[/code], [code]idle[/code] or [code]hidden[/code].
var visitor_state: String:
	get:
		return _heartbeat.state_name

## Heartbeats waiting for a connection.
var queued_heartbeats: int:
	get:
		return _heartbeat.queued_count

## Events waiting for the backend.
var queue_size: int:
	get:
		return _context.emitter.queue_size

## Events dropped because of the queue cap, their age or the rate limit.
var dropped_count: int:
	get:
		return _context.emitter.dropped_count

## Events the backend acknowledged.
var accepted_count: int:
	get:
		return _context.emitter.accepted_count

## Events the backend rejected.
var rejected_count: int:
	get:
		return _context.emitter.rejected_count

## Current backend connection status.
var connection_status: BackendConnection.Status:
	get:
		return _context.connection.status


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var connection: BackendConnection = BackendConnection.new()
	connection.name = "BackendConnection"
	add_child(connection)
	var emitter: AnalyticsEmitter = AnalyticsEmitter.new()
	emitter.name = "AnalyticsEmitter"
	add_child(emitter)
	var storage: BrowserStorage = BrowserStorage.new()
	var clock: ServerClock = ServerClock.new()
	emitter.setup(connection, storage, clock)
	_heartbeat = HeartbeatSender.new()
	_heartbeat.name = "HeartbeatSender"
	add_child(_heartbeat)
	_heartbeat.setup(connection, clock)
	_exit_reporter = ExitReporter.new()
	_exit_reporter.name = "ExitReporter"
	add_child(_exit_reporter)
	_exit_reporter.setup(emitter, connection, _heartbeat)
	var version: String = str(ProjectSettings.get_setting("application/config/version", _FALLBACK_VERSION))
	_context = AnalyticsContext.new(bridge, connection, emitter, _heartbeat, _exit_reporter, storage, version)
	_machine = StateMachine.new()
	_machine.name = "ConsentFlow"
	add_child(_machine)
	_machine.state_changed.connect(_on_state_changed)
	_machine.add_state(AwaitingConsentState.new(bridge))
	_machine.add_state(TrackingState.new(_context, EnvironmentConfig.resolve_backend_url()))
	_machine.add_state(DeclinedState.new())
	_machine.start(AwaitingConsentState.STATE_NAME)


func _on_state_changed(state_name: StringName) -> void:
	if state_name == AwaitingConsentState.STATE_NAME:
		return
	_decision = Decision.GRANTED if state_name == TrackingState.STATE_NAME else Decision.DECLINED
	decided.emit(_decision == Decision.GRANTED)


## Reports that the visitor continued from the progress saved in this browser.
func report_resumed(progress: VisitorProgress) -> void:
	_context.emitter.emit("experience_resumed", {
		"saved_age_seconds": maxi(0, int(_context.emitter.clock.local_now() - progress.last_activity_at)),
		"room_id": progress.current_room,
	})


## Reports that the visitor chose to start again and discard the saved progress.
func report_restarted() -> void:
	_context.emitter.emit("experience_restarted", {"had_progress": true})


## Reports that the visitor sat at the computer [param device_id].
func report_computer_opened(device_id: String) -> void:
	_context.emitter.emit("computer_opened", {"device_id": device_id})


## Reports that the visitor left the computer [param device_id] after [param seconds_open] seconds.
func report_computer_closed(device_id: String, seconds_open: int) -> void:
	_context.emitter.emit("computer_closed", {"device_id": device_id, "seconds_open": seconds_open})


## Reports that the visitor entered the room [param room_id] coming from [param from_room_id], empty when there was none.
func report_room_entered(room_id: String, from_room_id: String) -> void:
	_context.emitter.emit("room_entered", {"room_id": room_id, "from_room_id": from_room_id})


## Reports that the visitor left the room [param room_id] after [param seconds_in_room] seconds of active time.
func report_room_exited(room_id: String, seconds_in_room: int) -> void:
	_context.emitter.emit("room_exited", {"room_id": room_id, "seconds_in_room": seconds_in_room})


## Reports that the visitor completed the experience for [param reason].
func report_experience_completed(reason: String, active_seconds: int, rooms_visited: int) -> void:
	_context.emitter.emit("experience_completed", {
		"reason": reason, "active_seconds": active_seconds, "rooms_visited": rooms_visited,
	})


## Reports that the interest form was opened at the computer [param source_ref].
func report_interest_form_opened(source_ref: String) -> void:
	_context.emitter.emit("interest_form_opened", {"source_ref": source_ref})


## Reports that a registration of [param campus_interest] was stored from the computer [param source_ref].
func report_interest_form_submitted(campus_interest: String, source_ref: String) -> void:
	_context.emitter.emit("interest_form_submitted", {"campus_interest": campus_interest, "source_ref": source_ref})


## Reports that a submission failed. [param error_codes] must not carry personal data.
func report_interest_form_failed(error_codes: Array) -> void:
	_context.emitter.emit("interest_form_failed", {"error_codes": error_codes})


## Reports that the visitor accepted the terms of version [param terms_version].
func report_consent_accepted(terms_version: String) -> void:
	_context.emitter.emit("consent_accepted", {"terms_version": terms_version})


## Tells the analytics whether the experience is running ([code]active[/code]) or waiting for the visitor to choose.
func set_experience_phase(phase: String) -> void:
	_heartbeat.set_experience_active(phase == "active")


## Tells the analytics whether the page collapsed the experience.
func set_collapsed(is_collapsed: bool) -> void:
	_heartbeat.set_collapsed(is_collapsed)


## Reports that the visit ended, with [param reason]. Only the first report has an effect.
func report_exit(reason: String) -> void:
	_exit_reporter.report_exit(reason)


## Sets the function that returns the [code]room_id[/code] the visitor is in, used when the visit ends.
func set_room_provider(provider: Callable) -> void:
	_exit_reporter.room_provider = provider
