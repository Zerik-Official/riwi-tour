## Event types the experience may emit and the properties each one allows, following the catalog of the analytics
## contract. A property that is not listed is never sent.
class_name EventCatalog
extends RefCounted

## Types that are sent at once, without waiting for the next batch.
const IMMEDIATE_TYPES: PackedStringArray = ["experience_exited", "experience_completed"]

const _PROPERTIES: Dictionary[String, Dictionary] = {
	"experience_started": {
		"is_new_visitor": TYPE_BOOL, "load_ms": TYPE_INT, "platform": TYPE_STRING, "device_class": TYPE_STRING,
	},
	"experience_load_failed": {"stage": TYPE_STRING, "code": TYPE_STRING},
	"experience_resumed": {"saved_age_seconds": TYPE_INT, "room_id": TYPE_STRING},
	"experience_restarted": {"had_progress": TYPE_BOOL},
	"room_entered": {"room_id": TYPE_STRING, "from_room_id": TYPE_STRING},
	"room_exited": {"room_id": TYPE_STRING, "seconds_in_room": TYPE_INT},
	"computer_opened": {"device_id": TYPE_STRING},
	"computer_closed": {"device_id": TYPE_STRING, "seconds_open": TYPE_INT},
	"connection_lost": {"reason": TYPE_STRING},
	"connection_restored": {"offline_seconds": TYPE_INT, "queued_events": TYPE_INT},
	"experience_completed": {"reason": TYPE_STRING, "active_seconds": TYPE_INT, "rooms_visited": TYPE_INT},
	"experience_exited": {
		"reason": TYPE_STRING, "active_seconds": TYPE_INT, "last_room_id": TYPE_STRING, "synthetic": TYPE_BOOL,
	},
	"interest_cta_clicked": {"placement": TYPE_STRING},
	"interest_form_opened": {"source_ref": TYPE_STRING},
	"interest_form_submitted": {"campus_interest": TYPE_STRING, "source_ref": TYPE_STRING},
	"interest_form_failed": {"error_codes": TYPE_ARRAY},
	"consent_accepted": {"terms_version": TYPE_STRING},
}

## Types the queue never drops to respect the rate limit.
const _PROTECTED_PREFIXES: PackedStringArray = ["interest_form_"]
const _PROTECTED_TYPES: PackedStringArray = ["experience_exited", "experience_completed"]


## Returns [code]true[/code] when [param type] is a type of the catalog.
static func has_type(type: String) -> bool:
	return _PROPERTIES.has(type)


## Returns the problem found in [param properties] for [param type], or an empty string when they are valid: the type
## must be known and the properties must be exactly the ones the catalog lists, each of the listed kind.
static func validate(type: String, properties: Dictionary) -> String:
	if not _PROPERTIES.has(type):
		return "unknown event type '%s'" % type
	var allowed: Dictionary = _PROPERTIES[type]
	for key: Variant in properties:
		if not allowed.has(key):
			return "'%s' does not allow the property '%s'" % [type, key]
	for key: Variant in allowed:
		if not properties.has(key):
			return "'%s' is missing the property '%s'" % [type, key]
		if not _matches(properties[key], allowed[key]):
			return "'%s.%s' must be of kind %s" % [type, key, type_string(allowed[key])]
	return ""


## Returns [code]true[/code] for the types that must reach the backend even when the rate limit is exceeded.
static func is_protected(type: String) -> bool:
	if type in _PROTECTED_TYPES:
		return true
	for prefix: String in _PROTECTED_PREFIXES:
		if type.begins_with(prefix):
			return true
	return false


## Returns [code]true[/code] for the types that are sent without waiting for the next batch.
static func is_immediate(type: String) -> bool:
	return type in IMMEDIATE_TYPES


static func _matches(value: Variant, expected: int) -> bool:
	if expected == TYPE_FLOAT:
		return value is float or value is int
	return typeof(value) == expected
