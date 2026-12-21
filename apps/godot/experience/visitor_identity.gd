## Anonymous visitor identifier: a random UUID v4 persisted in [BrowserStorage].
## It never encodes personal data and identifies a browser, not a person.
class_name VisitorIdentity
extends RefCounted

const STORAGE_KEY: String = "riwi_visitor_uuid"

var _uuid: String
var _is_new: bool

## The UUID v4 in lowercase canonical form.
var uuid: String:
	get:
		return _uuid

## [code]true[/code] when the UUID was generated during this load instead of being read from storage.
var is_new: bool:
	get:
		return _is_new


func _init(uuid_value: String, is_new_value: bool) -> void:
	_uuid = uuid_value
	_is_new = is_new_value


## Returns the stored identity when it holds a valid UUID v4, otherwise generates and stores a new one.
static func load_or_create(storage: BrowserStorage) -> VisitorIdentity:
	var stored: String = storage.get_item(STORAGE_KEY).to_lower()
	if UuidV4.is_valid(stored):
		return VisitorIdentity.new(stored, false)
	var generated: String = UuidV4.generate()
	storage.set_item(STORAGE_KEY, generated)
	return VisitorIdentity.new(generated, true)
