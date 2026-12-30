## Channel with the web page that embeds the game, built on [code]window.postMessage[/code].
##
## The game only accepts messages that come from the parent window and from its own origin, and only the types of
## [PageMessage]; anything else is ignored. Without a parent window, which is the case in the editor, on desktop and in
## tests, the bridge is inert and [member is_embedded] is [code]false[/code].
class_name PageBridge
extends Node

enum Layout {
	EXPANDED,
	COLLAPSED,
}

## Emitted when the page reports the result of the analytics consent.
signal consent_received(analytics: bool)
## Emitted when the page expands or collapses the experience.
signal layout_changed(layout: Layout)
## Emitted when the page reports its language, [code]es[/code] or [code]en[/code].
signal locale_changed(locale: String)

const _FILTER_SCRIPT: String = (
	"window.addEventListener('message', function (event) {\n"
	+ "  if (event.source !== window.parent || event.origin !== window.location.origin) { return; }\n"
	+ "  var callback = window.riwiBridgeCallback;\n"
	+ "  if (callback) { callback(JSON.stringify(event.data)); }\n"
	+ "});"
)

var _is_embedded: bool = false
var _callback: JavaScriptObject = null

## [code]true[/code] when the game runs inside a page that can talk to it.
var is_embedded: bool:
	get:
		return _is_embedded


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("web"):
		return
	_is_embedded = bool(JavaScriptBridge.eval("window.parent !== window", true))
	if not _is_embedded:
		return
	_callback = JavaScriptBridge.create_callback(_on_raw_message)
	JavaScriptBridge.get_interface("window").riwiBridgeCallback = _callback
	JavaScriptBridge.eval(_FILTER_SCRIPT, true)


## Validates [param raw], which is the decoded content of a message from the page, and emits the matching signal.
## The browser listener calls it for every accepted message. Invalid messages are ignored.
func dispatch(raw: Variant) -> void:
	var message: Dictionary = PageMessage.parse(raw)
	match message.get("type"):
		PageMessage.CONSENT:
			consent_received.emit(message["analytics"])
		PageMessage.LAYOUT:
			layout_changed.emit(
				Layout.COLLAPSED if message["mode"] == PageMessage.LAYOUT_COLLAPSED else Layout.EXPANDED
			)
		PageMessage.LOCALE:
			locale_changed.emit(message["locale"])


## Tells the page that the identity exists and the session was created.
func announce_ready(visitor_uuid: String, session_id: String, experience_version: String) -> void:
	_post(PageMessage.READY, {
		"visitor_uuid": visitor_uuid,
		"session_id": session_id,
		"experience_version": experience_version,
	})


## Tells the page the state of the experience: [code]loading[/code], [code]choose[/code], [code]active[/code] or [code]error[/code].
func announce_state(state: String) -> void:
	_post(PageMessage.STATE, {"state": state})


## Tells the page that the game cannot start, with the stage that failed and a short code.
func announce_error(stage: String, code: String) -> void:
	_post(PageMessage.ERROR, {"stage": stage, "code": code})


## Tells the page whether a menu of the game is open, so it takes its own controls off the screen.
func announce_menu(is_open: bool) -> void:
	_post(PageMessage.MENU, {"open": is_open})


## Asks the page to collapse the experience and show the website.
func request_collapse() -> void:
	_post(PageMessage.REQUEST_COLLAPSE)


func _post(type: StringName, fields: Dictionary = {}) -> void:
	if not _is_embedded:
		return
	var payload: String = JSON.stringify(JSON.stringify(PageMessage.build(type, fields)))
	JavaScriptBridge.eval("window.parent.postMessage(JSON.parse(%s), window.location.origin);" % payload, true)


func _on_raw_message(arguments: Array) -> void:
	dispatch(JSON.parse_string(str(arguments[0])))
