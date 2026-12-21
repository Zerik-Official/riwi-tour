## Schedules lightning at random moments of a thunderstorm and reports how bright the flash is.
class_name LightningFlash
extends RefCounted

const _MIN_GAP_SECONDS: float = 5.0
const _MAX_GAP_SECONDS: float = 16.0
const _FLASH_SECONDS: float = 0.7

var _countdown: float = _MAX_GAP_SECONDS
var _age: float = _FLASH_SECONDS
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_random.randomize()


## Advances the schedule by [param delta] seconds and returns the brightness of the flash from 0 to 1.
## [param activity] is how thundery the weather is; lightning only starts while it is above one half.
func step(delta: float, activity: float) -> float:
	if _age < _FLASH_SECONDS:
		_age += delta
	elif activity > 0.5:
		_countdown -= delta
		if _countdown <= 0.0:
			_age = 0.0
			_countdown = _random.randf_range(_MIN_GAP_SECONDS, _MAX_GAP_SECONDS)
	return _brightness() * clampf(activity * 2.0 - 1.0, 0.0, 1.0)


func _brightness() -> float:
	if _age < 0.08:
		return 1.0
	if _age < 0.16:
		return 0.15
	if _age < 0.28:
		return 0.8
	return maxf(0.8 * (1.0 - (_age - 0.28) / (_FLASH_SECONDS - 0.28)), 0.0)
