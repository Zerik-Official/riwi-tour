## Drives the Sky3D sky of the high tier: the clock sets the time of day and the weather moves the clouds, the fog
## and the strength of the light away from the clear-day values the scene was tuned with.
##
## The weather fog is the built-in fog of the [Environment], which also works in the compatibility renderer, and it
## leaves the sky untouched so the clouds stay visible.
class_name Sky3DAtmosphere
extends AtmosphereApplier

const _LATITUDE: float = 0.19129
const _LONGITUDE: float = -1.30519
const _UTC_OFFSET: float = -5.0
const _CLOUD_INTENSITY_DIMMING: float = 0.5
const _EXPOSURE_DIMMING: float = 0.8
const _NIGHT_AMBIENT_LIFT: float = 2.0
const _NIGHT_SKY_CONTRIBUTION: float = 0.3
const _FOG_DENSITY_THRESHOLD: float = 0.0004
const _EXPONENTIAL_FOG_RATIO: float = 0.693
const _FLASH_EXPOSURE: float = 1.6
const _FLASH_AMBIENT: float = 1.4

var _sky: Sky3D
var _flare: SunFlare
var _base_cumulus_coverage: float
var _base_cirrus_coverage: float
var _base_cumulus_intensity: float
var _base_sun_energy: float
var _base_moon_energy: float
var _base_ambient_energy: float
var _base_exposure: float
var _base_sun_disk_intensity: float
var _base_flare_intensity: float
var _date: Dictionary = {}


func _init(sky: Sky3D, flare: SunFlare) -> void:
	_sky = sky
	_flare = flare
	var dome: SkyDome = sky.sky
	_base_cumulus_coverage = dome.cumulus_coverage
	_base_cirrus_coverage = dome.cirrus_coverage
	_base_cumulus_intensity = dome.cumulus_intensity
	_base_sun_energy = dome.sun_light_energy
	_base_moon_energy = dome.moon_light_energy
	_base_exposure = dome.exposure
	_base_sun_disk_intensity = dome.sun_disk_intensity
	_base_ambient_energy = sky.environment.ambient_light_energy
	_base_flare_intensity = flare.intensity
	var tod: TimeOfDay = sky.tod
	tod.game_time_enabled = false
	tod.system_sync = false
	tod.latitude = _LATITUDE
	tod.longitude = _LONGITUDE
	tod.utc = _UTC_OFFSET
	sky.night_sky_contribution = _NIGHT_SKY_CONTRIBUTION
	sky.environment.fog_sky_affect = 0.0


func set_date(date: Dictionary) -> void:
	if date == _date:
		return
	_date = date
	var tod: TimeOfDay = _sky.tod
	tod.year = int(date.year)
	tod.month = int(date.month)
	tod.day = int(date.day)


func apply(hours: float, sunrise: float, sunset: float, weather: WeatherProfile, flash: float) -> void:
	var dome: SkyDome = _sky.sky
	_sky.tod.current_time = hours
	dome.cumulus_coverage = lerpf(_base_cumulus_coverage, 1.0, weather.cloud_cover)
	dome.cirrus_coverage = lerpf(_base_cirrus_coverage, 1.0, weather.cloud_cover)
	dome.cumulus_intensity = _base_cumulus_intensity * (1.0 - weather.darkness * _CLOUD_INTENSITY_DIMMING)
	dome.sun_light_energy = _base_sun_energy * weather.light_scale
	dome.moon_light_energy = _base_moon_energy * weather.light_scale
	dome.sun_disk_intensity = _base_sun_disk_intensity * (1.0 - weather.cloud_cover)
	dome.exposure = _base_exposure * (1.0 - weather.darkness * _EXPOSURE_DIMMING) + flash * _FLASH_EXPOSURE
	var night_lift: float = lerpf(_NIGHT_AMBIENT_LIFT, 1.0, SkyPalette.daylight_at(hours, sunrise, sunset))
	_sky.environment.ambient_light_energy = _base_ambient_energy * weather.ambient_scale * night_lift \
		+ flash * _FLASH_AMBIENT
	_flare.intensity = _base_flare_intensity * (1.0 - weather.cloud_cover)
	_apply_fog(hours, sunrise, sunset, weather, flash)


func _apply_fog(hours: float, sunrise: float, sunset: float, weather: WeatherProfile, flash: float) -> void:
	var environment: Environment = _sky.environment
	environment.fog_enabled = weather.fog_density > _FOG_DENSITY_THRESHOLD
	if not environment.fog_enabled:
		return
	var colors: SkyColors = SkyPalette.at(hours, sunrise, sunset).weathered(weather.overcast, weather.darkness, flash)
	environment.fog_density = weather.fog_density * _EXPONENTIAL_FOG_RATIO
	environment.fog_light_color = colors.horizon
