## Decision of the visitor about the analytics in the installed game, where no web page asks for it. It uses the storage
## key of the page and never covers the personal data of the interest form.
class_name AnalyticsConsent
extends RefCounted

const STORAGE_KEY: String = "riwi_analytics_consent"
const _GRANTED: String = "granted"
const _DENIED: String = "denied"

var _storage: BrowserStorage

## Whether the visitor accepted the analytics.
var is_granted: bool:
	get:
		return _storage.get_item(STORAGE_KEY) == _GRANTED


func _init(storage: BrowserStorage) -> void:
	_storage = storage


## Stores that the visitor accepted the analytics.
func grant() -> void:
	_storage.set_item(STORAGE_KEY, _GRANTED)


## Stores that the visitor withdrew the permission, and deletes the identifier and the events kept in the device. The
## progress is kept.
func withdraw() -> void:
	_storage.set_item(STORAGE_KEY, _DENIED)
	_storage.remove_item(VisitorIdentity.STORAGE_KEY)
	_storage.remove_item(AnalyticsEmitter.QUEUE_KEY)
