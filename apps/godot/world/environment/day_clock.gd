## Clock of the day in Barranquilla that runs in real time from the last hour it was given.
##
## A correction moves the clock to the hour reported by the backend at a limited speed, so a drift or a different
## time zone is absorbed as a quick sweep of the sky and never as a cut.
class_name DayClock
extends RefCounted

const _HOURS_PER_DAY: float = 24.0
const _MS_PER_HOUR: float = 3600000.0

## Speed of a correction, in clock hours per real second.
const CORRECTION_SPEED: float = 1.0

var _anchor_hours: float
var _anchor_ticks: int
var _applied_correction: float = 0.0
var _pending_correction: float = 0.0
var _frozen: bool


func _init(start_hours: float, frozen: bool = false) -> void:
	_anchor_hours = start_hours
	_anchor_ticks = Time.get_ticks_msec()
	_frozen = frozen


## Hours since midnight in Barranquilla, from 0 to 24.
var hours: float:
	get:
		var elapsed: float = 0.0 if _frozen else float(Time.get_ticks_msec() - _anchor_ticks) / _MS_PER_HOUR
		return wrapf(_anchor_hours + elapsed + _applied_correction, 0.0, _HOURS_PER_DAY)


## Moves the clock toward [param target_hours] along the shortest way round the day.
func correct_to(target_hours: float) -> void:
	_pending_correction = wrapf(target_hours - hours + _HOURS_PER_DAY * 0.5, 0.0, _HOURS_PER_DAY) - _HOURS_PER_DAY * 0.5


## Applies the part of the pending correction that fits in [param delta] seconds.
func step(delta: float) -> void:
	if is_zero_approx(_pending_correction):
		return
	var applied: float = clampf(_pending_correction, -CORRECTION_SPEED * delta, CORRECTION_SPEED * delta)
	_applied_correction += applied
	_pending_correction -= applied
