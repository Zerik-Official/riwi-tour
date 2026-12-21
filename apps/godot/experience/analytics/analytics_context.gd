## Data shared by the states of [AnalyticsSession].
## Fields are written by the state that owns them and read by the states that follow.
class_name AnalyticsContext
extends RefCounted

## Channel with the page that embeds the game.
var bridge: PageBridge
## Connection to the backend; its status is [constant BackendConnection.Status.DISABLED] without a configured URL.
var connection: BackendConnection
## Collects the events and delivers them to the backend.
var emitter: AnalyticsEmitter
## Measures the play time and sends the heartbeats.
var heartbeat: HeartbeatSender
## Reports the end of the visit.
var exit_reporter: ExitReporter
## Browser storage that holds the visitor identity.
var storage: BrowserStorage
## Version of the running experience.
var experience_version: String
## Identity of the visitor, [code]null[/code] until the analytics consent is granted.
var identity: VisitorIdentity = null
## UUID v4 of this visit, empty until the analytics consent is granted.
var session_id: String = ""


func _init(
	bridge_value: PageBridge,
	connection_value: BackendConnection,
	emitter_value: AnalyticsEmitter,
	heartbeat_value: HeartbeatSender,
	exit_reporter_value: ExitReporter,
	storage_value: BrowserStorage,
	version_value: String
) -> void:
	bridge = bridge_value
	connection = connection_value
	emitter = emitter_value
	heartbeat = heartbeat_value
	exit_reporter = exit_reporter_value
	storage = storage_value
	experience_version = version_value
