## Immutable state of the sky over Barranquilla: the local clock, the sunrise and sunset, and the weather condition.
##
## It is built from the [code]GET /experience/environment[/code] response, from the device clock when the backend has
## not answered yet, or from a forced state used to check every combination. The weather is a closed list: a response
## that is [code]stale[/code] for too long, has no weather or names an unknown condition keeps the last valid one.
class_name EnvironmentSnapshot
extends RefCounted

## Phases of the day reported by the backend.
enum Phase { NIGHT, DAWN, DAY, DUSK }

## Weather conditions of the backend contract.
enum Condition { CLEAR, PARTLY_CLOUDY, CLOUDY, FOG, DRIZZLE, RAIN, HEAVY_RAIN, THUNDERSTORM }

## Sunrise used while the backend has not reported one, in local hours.
const DEFAULT_SUNRISE_HOURS: float = 6.1
## Sunset used while the backend has not reported one, in local hours.
const DEFAULT_SUNSET_HOURS: float = 17.7
## Seconds after which a [code]stale[/code] reading is considered too old to be shown.
const MAX_STALE_AGE_SECONDS: float = 10800.0

const _BOGOTA_UTC_OFFSET_SECONDS: float = -18000.0
const _MAX_CACHE_AGE_SECONDS: float = 120.0
const _ISO_PREFIX_LENGTH: int = 19
const _FORCED_HOURS: Dictionary[Phase, float] = {
	Phase.NIGHT: 22.0,
	Phase.DAWN: DEFAULT_SUNRISE_HOURS + 0.15,
	Phase.DAY: 10.5,
	Phase.DUSK: DEFAULT_SUNSET_HOURS - 0.3,
}

var _hours: float
var _sunrise_hours: float
var _sunset_hours: float
var _year: int
var _month: int
var _day: int
var _reported_phase: Phase
var _condition: Condition


func _init(hours: float, sunrise_hours: float, sunset_hours: float, date: Dictionary, reported_phase: Phase,
		condition: Condition) -> void:
	_hours = hours
	_sunrise_hours = sunrise_hours
	_sunset_hours = sunset_hours
	_year = int(date.get("year", 2026))
	_month = int(date.get("month", 1))
	_day = int(date.get("day", 1))
	_reported_phase = reported_phase
	_condition = condition


## Builds the starting state: a clear day at [param unix_time] converted to the Barranquilla time zone.
static func from_device_clock(unix_time: float) -> EnvironmentSnapshot:
	var local: Dictionary = Time.get_datetime_dict_from_unix_time(int(unix_time + _BOGOTA_UTC_OFFSET_SECONDS))
	var hours: float = _hours_of(local)
	return EnvironmentSnapshot.new(hours, DEFAULT_SUNRISE_HOURS, DEFAULT_SUNSET_HOURS, local,
		SkyPalette.phase_at(hours, DEFAULT_SUNRISE_HOURS, DEFAULT_SUNSET_HOURS), Condition.CLEAR)


## Builds a state from a backend response, or returns [code]null[/code] when [code]local_time[/code] is unusable.
## The weather of the response is used only when it is a known condition that is not too stale; otherwise the
## condition of [param previous] is kept. [param unix_time] is the device clock, used to discount the age of a
## cached response when it is plausible.
static func from_response(response: Dictionary, previous: EnvironmentSnapshot, unix_time: float) -> EnvironmentSnapshot:
	var local: Dictionary = _parse_iso(response.get("local_time"))
	if local.is_empty():
		return null
	var age: float = clampf(unix_time - float(response.get("generated_at", unix_time)), 0.0, _MAX_CACHE_AGE_SECONDS)
	var hours: float = wrapf(_hours_of(local) + age / 3600.0, 0.0, 24.0)
	var sunrise: float = _hours_or(response.get("sunrise"), previous._sunrise_hours)
	var sunset: float = _hours_or(response.get("sunset"), previous._sunset_hours)
	var condition: Condition = _condition_of(response.get("weather"), unix_time, previous._condition)
	return EnvironmentSnapshot.new(hours, sunrise, sunset, local, _phase_from_name(str(response.get("phase", "")),
		SkyPalette.phase_at(hours, sunrise, sunset)), condition)


## Builds a forced state from a list such as [code]night,rain[/code], with one phase and one condition in any order.
## A missing half keeps the one of [param base]. Returns [code]null[/code] when no word is recognised.
static func from_forced(request: String, base: EnvironmentSnapshot) -> EnvironmentSnapshot:
	var phase: int = -1
	var condition: int = -1
	for word: String in request.to_lower().split(",", false):
		var name: String = word.strip_edges()
		if Phase.keys().has(name.to_upper()):
			phase = Phase[name.to_upper()]
		elif Condition.keys().has(name.to_upper()):
			condition = Condition[name.to_upper()]
		else:
			push_warning("[Environment] ignoring unknown forced value '%s'" % name)
	if phase < 0 and condition < 0:
		return null
	var hours: float = base._hours if phase < 0 else _FORCED_HOURS[phase]
	var kept_condition: Condition = base._condition if condition < 0 else condition as Condition
	return EnvironmentSnapshot.new(hours, DEFAULT_SUNRISE_HOURS, DEFAULT_SUNSET_HOURS, base._date(),
		SkyPalette.phase_at(hours, DEFAULT_SUNRISE_HOURS, DEFAULT_SUNSET_HOURS), kept_condition)


## Returns the lowercase name of [param phase], as the backend writes it.
static func phase_name(phase: Phase) -> String:
	return Phase.keys()[phase].to_lower()


## Returns the lowercase name of [param condition], as the backend writes it.
static func condition_name(condition: Condition) -> String:
	return Condition.keys()[condition].to_lower()


## Local hours, from 0 to 24, at the moment the state was received.
var hours: float:
	get:
		return _hours

## Local hour of the sunrise.
var sunrise_hours: float:
	get:
		return _sunrise_hours

## Local hour of the sunset.
var sunset_hours: float:
	get:
		return _sunset_hours

## Local date as a dictionary with [code]year[/code], [code]month[/code] and [code]day[/code].
var date: Dictionary:
	get:
		return _date()

## Phase named by the source of the state.
var reported_phase: Phase:
	get:
		return _reported_phase

## Weather condition to show.
var condition: Condition:
	get:
		return _condition


func _date() -> Dictionary:
	return {"year": _year, "month": _month, "day": _day}


static func _condition_of(weather: Variant, unix_time: float, fallback: Condition) -> Condition:
	if not weather is Dictionary:
		return fallback
	var name: String = str(weather.get("condition", "")).to_upper()
	if not Condition.keys().has(name):
		return fallback
	if bool(weather.get("stale", false)):
		var age: float = unix_time - float(weather.get("observed_at", 0.0))
		if age > MAX_STALE_AGE_SECONDS:
			return fallback
	return Condition[name]


static func _phase_from_name(name: String, fallback: Phase) -> Phase:
	var key: String = name.to_upper()
	return Phase[key] if Phase.keys().has(key) else fallback


static func _parse_iso(value: Variant) -> Dictionary:
	if not value is String or (value as String).length() < _ISO_PREFIX_LENGTH:
		return {}
	var text: String = (value as String).substr(0, _ISO_PREFIX_LENGTH)
	if text[4] != "-" or text[7] != "-" or text[10] != "T" or text[13] != ":" or text[16] != ":":
		return {}
	var parsed: Dictionary = Time.get_datetime_dict_from_datetime_string(text, false)
	if parsed.is_empty() or int(parsed.get("month", 0)) < 1 or int(parsed.get("year", 0)) < 2000:
		return {}
	return parsed


static func _hours_of(local: Dictionary) -> float:
	return float(local.hour) + float(local.minute) / 60.0 + float(local.second) / 3600.0


static func _hours_or(value: Variant, fallback: float) -> float:
	var parsed: Dictionary = _parse_iso(value)
	return fallback if parsed.is_empty() else _hours_of(parsed)
