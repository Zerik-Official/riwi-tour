## Unix time corrected with the clock of the backend, so a wrong device clock does not shift [code]occurred_at[/code].
class_name ServerClock
extends RefCounted

var _skew: float = 0.0
var _local_time: Callable

## Seconds to add to the device clock to get the server time; zero until the backend reports its time.
var skew: float:
	get:
		return _skew


## [param local_time] returns the device Unix time in seconds; it is replaceable so tests control the clock.
func _init(local_time: Callable = Time.get_unix_time_from_system) -> void:
	_local_time = local_time


## Remembers the difference between [param server_time] and the device clock.
func sync(server_time: float) -> void:
	_skew = server_time - float(_local_time.call())


## Returns the current Unix time corrected with the server clock.
func now() -> float:
	return float(_local_time.call()) + _skew


## Returns the device Unix time without any correction.
func local_now() -> float:
	return float(_local_time.call())
