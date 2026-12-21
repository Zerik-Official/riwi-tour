## Ordered queue of items waiting for the backend, kept in memory and persisted in the browser storage so a reload
## does not lose them. It holds at most [member max_items] items and drops the ones older than
## [member max_age_seconds], oldest first, and counts what it drops.
class_name EventQueue
extends RefCounted

## Age that no item ever reaches, for queues that never expire.
const NEVER_EXPIRES: float = 1.0e18

## Items kept at most.
var max_items: int
## Age in seconds after which an item is dropped.
var max_age_seconds: float

var _storage: BrowserStorage
var _storage_key: String
var _id_key: String
var _items: Array[Dictionary] = []
var _dropped: int = 0
var _is_dirty: bool = false

## Number of items waiting.
var size: int:
	get:
		return _items.size()

## Number of items dropped because of the cap or their age since the queue was created.
var dropped_count: int:
	get:
		return _dropped


func _init(
	storage: BrowserStorage, storage_key: String, id_key: String, max_items_value: int, max_age_value: float
) -> void:
	_storage = storage
	_storage_key = storage_key
	_id_key = id_key
	max_items = max_items_value
	max_age_seconds = max_age_value


## Replaces the content with the items persisted by a previous page load, dropping the expired ones.
func load_persisted(now: float) -> void:
	var stored: String = _storage.get_item(_storage_key)
	var parsed: Variant = JSON.parse_string(stored) if not stored.is_empty() else null
	_items.clear()
	if parsed is Array:
		for item: Variant in parsed:
			if item is Dictionary and item.has(_id_key) and item.get("occurred_at") is float:
				_items.append(item)
	_drop_expired(now)
	_is_dirty = true


## Appends [param item], dropping the oldest items beyond [member max_items]. Returns how many items were dropped.
func push(item: Dictionary, now: float) -> int:
	_items.append(item)
	_is_dirty = true
	var before: int = _dropped
	_drop_expired(now)
	while _items.size() > max_items:
		_items.remove_at(0)
		_dropped += 1
	return _dropped - before


## Returns up to [param count] items from the front, in order, skipping the ones whose id is in [param skip_ids].
func peek(count: int, skip_ids: Dictionary = {}) -> Array[Dictionary]:
	var batch: Array[Dictionary] = []
	for item: Dictionary in _items:
		if skip_ids.has(item[_id_key]):
			continue
		batch.append(item)
		if batch.size() == count:
			break
	return batch


## Removes the items whose id is in [param ids]. Returns how many were removed.
func remove(ids: Array) -> int:
	var removed: int = 0
	var kept: Array[Dictionary] = []
	for item: Dictionary in _items:
		if item[_id_key] in ids:
			removed += 1
		else:
			kept.append(item)
	if removed > 0:
		_items = kept
		_is_dirty = true
	return removed


## Writes the queue to the storage when it changed since the last write.
func persist() -> void:
	if not _is_dirty:
		return
	_is_dirty = false
	if _items.is_empty():
		_storage.remove_item(_storage_key)
		return
	_storage.set_item(_storage_key, JSON.stringify(_items))


func _drop_expired(now: float) -> void:
	while not _items.is_empty() and now - float(_items[0].get("occurred_at", now)) > max_age_seconds:
		_items.remove_at(0)
		_dropped += 1
