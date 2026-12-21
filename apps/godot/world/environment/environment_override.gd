## Reads the forced environment state requested for this run, such as [code]night,rain[/code].
##
## It comes, in order, from the [code]env[/code] query parameter of the game page or of the page that embeds it, from
## the [code]--env=[/code] user argument of a desktop or editor run, and from the [code]RIWI_ENV[/code] key of the
## [code].env[/code] file. A forced run never contacts the backend and its clock does not advance.
class_name EnvironmentOverride
extends RefCounted

## Key of the [code].env[/code] file that forces a state.
const ENV_FILE_KEY: String = "RIWI_ENV"

const _ARGUMENT_PREFIX: String = "--env="
const _QUERY: String = "(function () { try { var own = new URLSearchParams(window.location.search).get('env'); " \
	+ "if (own) { return own; } return new URLSearchParams(window.parent.location.search).get('env') || ''; } " \
	+ "catch (error) { return ''; } })()"


## Returns the requested state, or an empty string when the run is not forced.
static func requested() -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval(_QUERY, true)).strip_edges()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(_ARGUMENT_PREFIX):
			return argument.trim_prefix(_ARGUMENT_PREFIX).strip_edges()
	return EnvironmentConfig.load_file().get_value(ENV_FILE_KEY).strip_edges()
