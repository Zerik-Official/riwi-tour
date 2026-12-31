## Waits for the visitor to decide on the analytics consent. No identifier exists and nothing is sent meanwhile.
## Without a page that embeds the game, the installed game uses what the visitor chose in the [Lobby], the editor tracks,
## as it did before the consent existed, and a game opened alone in a browser does not.
class_name AwaitingConsentState
extends State

const STATE_NAME: StringName = &"awaiting_consent"

var _bridge: PageBridge


func _init(bridge: PageBridge) -> void:
	name = STATE_NAME
	_bridge = bridge


func enter() -> void:
	if not _bridge.is_embedded:
		_decide(OS.has_feature("editor") or _is_granted_in_lobby())
		return
	_bridge.consent_received.connect(_decide)


func exit() -> void:
	if _bridge.consent_received.is_connected(_decide):
		_bridge.consent_received.disconnect(_decide)


func _is_granted_in_lobby() -> bool:
	return OS.has_feature("installed") and AnalyticsConsent.new(BrowserStorage.new()).is_granted


func _decide(granted: bool) -> void:
	transition_requested.emit(TrackingState.STATE_NAME if granted else DeclinedState.STATE_NAME)
