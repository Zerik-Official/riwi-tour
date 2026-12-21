## Position of the sun for the tiers that do not run Sky3D: it rises in the east at the sunrise, crosses the southern
## sky and sets in the west at the sunset, then keeps going under the horizon through the night.
class_name SunPath
extends RefCounted

const _NOON_ELEVATION: float = deg_to_rad(56.0)
const _MIDNIGHT_ELEVATION: float = deg_to_rad(-56.0)
const _EAST_AZIMUTH: float = PI * 0.5


## Returns the unit vector that points from the world to the sun at [param hours]. North is -Z and east is +X.
static func direction_to_sun(hours: float, sunrise: float, sunset: float) -> Vector3:
	var day_length: float = sunset - sunrise
	var elapsed: float = wrapf(hours - sunrise, 0.0, 24.0)
	var elevation: float
	var azimuth: float
	if elapsed < day_length:
		var progress: float = elapsed / day_length
		elevation = _NOON_ELEVATION * sin(PI * progress)
		azimuth = _EAST_AZIMUTH + PI * progress
	else:
		var progress: float = (elapsed - day_length) / (24.0 - day_length)
		elevation = _MIDNIGHT_ELEVATION * sin(PI * progress)
		azimuth = _EAST_AZIMUTH + PI + PI * progress
	return Vector3(sin(azimuth) * cos(elevation), sin(elevation), -cos(azimuth) * cos(elevation)).normalized()
