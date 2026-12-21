## Colours of the sky and the light for every moment of the day, interpolated between four keyframes.
##
## The day keyframe is the clear-day look of the exterior scene. Night, dawn and dusk are blended in and out around
## the sunrise and the sunset, so the change between phases is continuous.
class_name SkyPalette
extends RefCounted

## Hours on each side of the sunrise and of the sunset that count as dawn and dusk.
const TWILIGHT_HALF_WIDTH: float = 0.75
## Hours after the sunrise at which the day palette is complete, and before the sunset at which it starts to fade.
const DAY_BLEND_HOURS: float = 1.5
## Hours before the sunrise at which the night palette ends, and after the sunset at which it is complete.
const NIGHT_BLEND_HOURS: float = 1.0
## Peak energy of the sun light on a clear day.
const SUN_ENERGY: float = 1.4
## Peak energy of the moon light on a clear night.
const MOON_ENERGY: float = 0.3
## Ambient light energy on a clear day.
const DAY_AMBIENT_ENERGY: float = 0.9
## Ambient light energy on a clear night.
const NIGHT_AMBIENT_ENERGY: float = 0.7

static var _night: SkyColors = SkyColors.new(Color(0.015, 0.03, 0.09), Color(0.05, 0.08, 0.17),
	Color(0.02, 0.03, 0.05), Color(0.03, 0.05, 0.12), Color(0.2, 0.26, 0.42), Color(0.57, 0.78, 0.96))
static var _dawn: SkyColors = SkyColors.new(Color(0.36, 0.42, 0.7), Color(0.98, 0.68, 0.5),
	Color(0.3, 0.28, 0.35), Color(0.88, 0.7, 0.64), Color(0.62, 0.56, 0.64), Color(1.0, 0.72, 0.52))
static var _day: SkyColors = SkyColors.new(Color(0.3, 0.52, 0.85), Color(0.66, 0.79, 0.93),
	Color(0.32, 0.36, 0.42), Color(0.62, 0.78, 0.95), Color(0.56, 0.62, 0.72), Color(1.0, 0.98, 0.94))
static var _dusk: SkyColors = SkyColors.new(Color(0.28, 0.3, 0.6), Color(1.0, 0.55, 0.35),
	Color(0.3, 0.26, 0.34), Color(0.92, 0.6, 0.46), Color(0.6, 0.5, 0.6), Color(1.0, 0.58, 0.34))


## Returns the phase that contains [param hours] for the given sunrise and sunset.
static func phase_at(hours: float, sunrise: float, sunset: float) -> EnvironmentSnapshot.Phase:
	if absf(hours - sunrise) <= TWILIGHT_HALF_WIDTH:
		return EnvironmentSnapshot.Phase.DAWN
	if absf(hours - sunset) <= TWILIGHT_HALF_WIDTH:
		return EnvironmentSnapshot.Phase.DUSK
	if hours > sunrise and hours < sunset:
		return EnvironmentSnapshot.Phase.DAY
	return EnvironmentSnapshot.Phase.NIGHT


## Returns the clear-day colours, the look the exterior scene was tuned with.
static func day() -> SkyColors:
	return _day


## Returns the colours at [param hours] for the given sunrise and sunset.
static func at(hours: float, sunrise: float, sunset: float) -> SkyColors:
	var morning: float = hours - sunrise
	var evening: float = hours - sunset
	if morning < -NIGHT_BLEND_HOURS or evening > NIGHT_BLEND_HOURS:
		return _night
	if morning < 0.0:
		return _night.mixed(_dawn, _ease((morning + NIGHT_BLEND_HOURS) / NIGHT_BLEND_HOURS))
	if morning < DAY_BLEND_HOURS:
		return _dawn.mixed(_day, _ease(morning / DAY_BLEND_HOURS))
	if evening < -DAY_BLEND_HOURS:
		return _day
	if evening < 0.0:
		return _day.mixed(_dusk, _ease((evening + DAY_BLEND_HOURS) / DAY_BLEND_HOURS))
	return _dusk.mixed(_night, _ease(evening / NIGHT_BLEND_HOURS))


## Returns the ambient light energy at [param hours], from the night value to the day value.
static func ambient_energy_at(hours: float, sunrise: float, sunset: float) -> float:
	var daylight: float = daylight_at(hours, sunrise, sunset)
	return lerpf(NIGHT_AMBIENT_ENERGY, DAY_AMBIENT_ENERGY, daylight)


## Returns how much daylight there is at [param hours], from 0 at night to 1 at midday.
static func daylight_at(hours: float, sunrise: float, sunset: float) -> float:
	return smoothstep(-NIGHT_BLEND_HOURS * 0.5, DAY_BLEND_HOURS, minf(hours - sunrise, sunset - hours + NIGHT_BLEND_HOURS * 0.5))


static func _ease(weight: float) -> float:
	return smoothstep(0.0, 1.0, weight)
