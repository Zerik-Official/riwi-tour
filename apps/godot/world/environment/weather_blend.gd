## Fades from one weather profile to the next over several seconds, so a change of condition is never a cut.
class_name WeatherBlend
extends RefCounted

## Seconds a change of condition takes.
const FADE_SECONDS: float = 8.0

var _from: WeatherProfile
var _to: WeatherProfile
var _current: WeatherProfile
var _progress: float = 1.0


func _init(start: WeatherProfile) -> void:
	_from = start
	_to = start
	_current = start


## Profile the weather shows right now.
var current: WeatherProfile:
	get:
		return _current

## Whether a fade is still running.
var is_fading: bool:
	get:
		return _progress < 1.0


## Starts fading from what is shown now to [param target]. The same profile as the current target changes nothing.
func fade_to(target: WeatherProfile) -> void:
	if target == _to:
		return
	_from = _current
	_to = target
	_progress = 0.0


## Advances the fade by [param delta] seconds.
func step(delta: float) -> void:
	if _progress >= 1.0:
		return
	_progress = minf(_progress + delta / FADE_SECONDS, 1.0)
	_current = WeatherProfile.mixed(_from, _to, smoothstep(0.0, 1.0, _progress))
