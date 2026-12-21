## The catalog of computers and screens of [code]GET /experience/displays[/code].
class_name DisplayCatalog
extends RefCounted

const _MAX_ITEMS: int = 256

var revision: int = 0
## Whether each computer is on, by computer id.
var computers_on: Dictionary[String, bool] = {}
## The screens by id.
var screens: Dictionary[String, DisplayEntry] = {}


## Returns the catalog described by [param data], or [code]null[/code] when it is malformed. Items that are not
## usable are skipped, so one wrong screen never hides the others.
static func from_dictionary(data: Dictionary) -> DisplayCatalog:
	if not data.get("screens") is Array or not data.get("computers") is Array:
		return null
	var catalog: DisplayCatalog = DisplayCatalog.new()
	catalog.revision = int(data.get("revision", 0))
	for item: Variant in (data["computers"] as Array).slice(0, _MAX_ITEMS):
		if item is Dictionary and not str(item.get("id", "")).is_empty():
			catalog.computers_on[str(item["id"])] = str(item.get("power", "on")) == "on"
	for item: Variant in (data["screens"] as Array).slice(0, _MAX_ITEMS):
		if not item is Dictionary:
			continue
		var entry: DisplayEntry = DisplayEntry.from_dictionary(item)
		if entry != null:
			catalog.screens[entry.id] = entry
	return catalog
