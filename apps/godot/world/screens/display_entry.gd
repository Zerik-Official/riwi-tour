## One screen of the catalog of displays.
class_name DisplayEntry
extends RefCounted

var id: String = ""
var kind: String = ""
var room: String = ""
var computer_id: String = ""
## Power the backend set for this screen.
var power_on: bool = true
## Power after taking the computer it belongs to into account.
var effective_on: bool = true
## Content to show, or [code]null[/code] to show the default one.
var content: DisplayContent = null


## Returns the entry described by [param data], or [code]null[/code] when it has no id.
static func from_dictionary(data: Dictionary) -> DisplayEntry:
	var entry: DisplayEntry = DisplayEntry.new()
	entry.id = str(data.get("id", ""))
	if entry.id.is_empty():
		return null
	entry.kind = str(data.get("kind", ""))
	entry.room = str(data.get("room", ""))
	entry.computer_id = str(data.get("computer_id", "")) if data.get("computer_id") != null else ""
	entry.power_on = str(data.get("power", "on")) == "on"
	entry.effective_on = str(data.get("effective_power", data.get("power", "on"))) == "on"
	if data.get("content") is Dictionary:
		entry.content = DisplayContent.from_dictionary(data["content"])
	return entry
