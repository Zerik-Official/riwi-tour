## Identity and backend channel of the visit, which exist only after the visitor accepts the analytics.
##
## Runs as a [StateMachine]: wait for the consent, then track or stay anonymous. The decision is taken once per page
## load. The node keeps working while the experience is collapsed, so the connection is not lost.
class_name AnalyticsSession
extends Node

const _FALLBACK_VERSION: String = "0.0.0"

## Channel with the page that embeds the game.
@export var bridge: PageBridge

var _context: AnalyticsContext
var _machine: StateMachine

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

## Current backend connection status.
var connection_status: BackendConnection.Status:
	get:
		return _context.connection.status


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var connection: BackendConnection = BackendConnection.new()
	connection.name = "BackendConnection"
	add_child(connection)
	var version: String = str(ProjectSettings.get_setting("application/config/version", _FALLBACK_VERSION))
	_context = AnalyticsContext.new(bridge, connection, BrowserStorage.new(), version)
	_machine = StateMachine.new()
	_machine.name = "ConsentFlow"
	add_child(_machine)
	_machine.add_state(AwaitingConsentState.new(bridge))
	_machine.add_state(TrackingState.new(_context, EnvironmentConfig.resolve_backend_url()))
	_machine.add_state(DeclinedState.new())
	_machine.start(AwaitingConsentState.STATE_NAME)
