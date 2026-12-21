## Description of the device that runs the experience, sent to the backend in [code]hello[/code].
## It carries no user agent string and no screen size.
class_name ClientInfo
extends RefCounted

const DEFAULT_LOCALE: String = "es"


## Returns [code]platform[/code] ([code]web[/code], [code]desktop[/code] or [code]editor[/code]),
## [code]device_class[/code] ([code]mobile[/code] or [code]desktop[/code]) and the current [code]locale[/code].
static func describe() -> Dictionary:
	return {
		"platform": platform(),
		"device_class": device_class(),
		"locale": locale(),
	}


## Returns [code]mobile[/code] on a touchscreen and [code]desktop[/code] otherwise.
static func device_class() -> String:
	return "mobile" if DisplayServer.is_touchscreen_available() else "desktop"


## Returns where the game runs: [code]web[/code], [code]editor[/code] or [code]desktop[/code].
static func platform() -> String:
	if OS.has_feature("web"):
		return "web"
	return "editor" if OS.has_feature("editor") else "desktop"


## Returns the language of the visible texts, [code]es[/code] or [code]en[/code].
static func locale() -> String:
	var current: String = TranslationServer.get_locale().substr(0, 2)
	return current if current in PageMessage.SUPPORTED_LOCALES else DEFAULT_LOCALE
