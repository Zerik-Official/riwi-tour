## What a screen shows, as announced by the catalog of displays.
class_name DisplayContent
extends RefCounted

## Kind of content.
enum Kind { IMAGE, VIDEO }
## How the content fills the screen.
enum Fit { COVER, CONTAIN }

const _SHA256_LENGTH: int = 64

var kind: Kind = Kind.IMAGE
var url: String = ""
var sha256: String = ""
var bytes: int = 0
var width: int = 0
var height: int = 0
var fit: Fit = Fit.COVER
var loops: bool = true


## Returns the content described by [param data], or [code]null[/code] when it is not usable.
static func from_dictionary(data: Dictionary) -> DisplayContent:
	var content: DisplayContent = DisplayContent.new()
	match str(data.get("type", "")):
		"image":
			content.kind = Kind.IMAGE
		"video":
			content.kind = Kind.VIDEO
		_:
			return null
	content.url = str(data.get("url", ""))
	content.sha256 = str(data.get("sha256", "")).to_lower()
	if content.url.is_empty() or content.sha256.length() != _SHA256_LENGTH:
		return null
	content.bytes = maxi(0, int(data.get("bytes", 0)))
	content.width = maxi(0, int(data.get("width", 0)))
	content.height = maxi(0, int(data.get("height", 0)))
	content.fit = Fit.CONTAIN if str(data.get("fit", "cover")) == "contain" else Fit.COVER
	content.loops = bool(data.get("loop", true))
	return content
