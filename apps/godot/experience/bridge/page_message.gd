## Validation of the messages exchanged with the web page that embeds the game.
## Every message is a JSON object with a [code]type[/code] that starts with [code]riwi:[/code] and [code]version: 1[/code].
class_name PageMessage
extends RefCounted

const VERSION: int = 1

const CONSENT: StringName = &"riwi:consent"
const LAYOUT: StringName = &"riwi:layout"
const LOCALE: StringName = &"riwi:locale"
const READY: StringName = &"riwi:ready"
const STATE: StringName = &"riwi:state"
const ERROR: StringName = &"riwi:error"
const REQUEST_COLLAPSE: StringName = &"riwi:request_collapse"
const MENU: StringName = &"riwi:menu"

const LAYOUT_EXPANDED: String = "expanded"
const LAYOUT_COLLAPSED: String = "collapsed"
const SUPPORTED_LOCALES: PackedStringArray = ["es", "en"]


## Returns the message built from [param raw] with its [code]type[/code] as a [StringName], or an empty dictionary
## when [param raw] is not a valid message sent by the page: a wrong shape, an unknown type, another version or a
## field of the wrong type or value.
static func parse(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var data: Dictionary = raw
	if not _is_version_one(data.get("version")) or not data.get("type") is String:
		return {}
	var type: StringName = StringName(data["type"])
	match type:
		CONSENT:
			if data.get("analytics") is bool:
				return {"type": type, "analytics": data["analytics"]}
		LAYOUT:
			var mode: Variant = data.get("mode")
			if mode is String and mode in [LAYOUT_EXPANDED, LAYOUT_COLLAPSED]:
				return {"type": type, "mode": mode}
		LOCALE:
			var locale: Variant = data.get("locale")
			if locale is String and locale in SUPPORTED_LOCALES:
				return {"type": type, "locale": locale}
	return {}


## Returns the message sent to the page: [param fields] plus the [code]type[/code] and the protocol version.
static func build(type: StringName, fields: Dictionary = {}) -> Dictionary:
	var message: Dictionary = fields.duplicate()
	message["type"] = String(type)
	message["version"] = VERSION
	return message


static func _is_version_one(value: Variant) -> bool:
	return (value is int or value is float) and int(value) == VERSION and float(value) == float(VERSION)
