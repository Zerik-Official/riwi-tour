## Derives the HTTP origin of the backend from the WebSocket URL that is already configured.
##
## The WebSocket endpoint and the REST endpoints live on the same host, so a single setting
## ([constant EnvironmentConfig.BACKEND_URL_KEY]) is enough to reach both.
class_name BackendRestUrl
extends RefCounted


## Returns the origin ([code]scheme://host[:port][/code] without a trailing slash) that serves the REST API of the
## backend at [param websocket_url], or an empty string when the URL is empty or has no usable scheme.
## [code]ws[/code] becomes [code]http[/code] and [code]wss[/code] becomes [code]https[/code]; the path, query and
## fragment are dropped.
static func from_websocket_url(websocket_url: String) -> String:
	var trimmed: String = websocket_url.strip_edges()
	var scheme_end: int = trimmed.find("://")
	if scheme_end <= 0:
		return ""
	var http_scheme: String = _http_scheme(trimmed.substr(0, scheme_end).to_lower())
	if http_scheme.is_empty():
		return ""
	var authority: String = trimmed.substr(scheme_end + 3)
	for separator: String in ["/", "?", "#"]:
		var position: int = authority.find(separator)
		if position >= 0:
			authority = authority.substr(0, position)
	if authority.is_empty():
		return ""
	return "%s://%s" % [http_scheme, authority]


static func _http_scheme(scheme: String) -> String:
	match scheme:
		"ws", "http":
			return "http"
		"wss", "https":
			return "https"
		_:
			return ""
