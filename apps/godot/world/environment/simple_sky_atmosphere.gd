## Drives the sky of the medium and low tiers, the [LightSky], with plain colour values. Nothing here
## reads the time on the GPU; the colours, the fog and the single directional light are recomputed on the CPU from the
## clock and the weather a few times per second.
class_name SimpleSkyAtmosphere
extends AtmosphereApplier

const _FOG_DENSITY_THRESHOLD: float = 0.0004
const _EXPONENTIAL_FOG_RATIO: float = 0.693
const _FLASH_AMBIENT: float = 1.0
const _FLASH_LIGHT: float = 1.4
## The Compatibility renderer adds a light with shadows over the finished picture, which makes it brighter than one
## without them or than any light of the other renderers. This makes up for it.
const _SINGLE_PASS_SCALE: float = 1.6
const _SUN_WEIGHT_RANGE: Vector2 = Vector2(-0.02, 0.12)
const _MOON_WEIGHT_RANGE: Vector2 = Vector2(-0.12, 0.0)

var _environment: Environment
var _light_sky: LightSky
var _sun: DirectionalLight3D


func _init(environment: Environment, sun: DirectionalLight3D, light_sky: LightSky) -> void:
	_environment = environment
	_sun = sun
	_light_sky = light_sky


func apply(hours: float, sunrise: float, sunset: float, weather: WeatherProfile, flash: float) -> void:
	var colors: SkyColors = SkyPalette.at(hours, sunrise, sunset).weathered(weather.overcast, weather.darkness, flash)
	var to_sun: Vector3 = SunPath.direction_to_sun(hours, sunrise, sunset)
	_environment.background_color = colors.flat
	_light_sky.paint(colors, to_sun, weather.cloud_cover, SkyPalette.daylight_at(hours, sunrise, sunset))
	_environment.ambient_light_color = colors.ambient
	_environment.ambient_light_energy = SkyPalette.ambient_energy_at(hours, sunrise, sunset) * weather.ambient_scale \
		+ flash * _FLASH_AMBIENT
	_environment.fog_enabled = weather.fog_density > _FOG_DENSITY_THRESHOLD
	if _environment.fog_enabled:
		_environment.fog_density = weather.fog_density * _EXPONENTIAL_FOG_RATIO
		_environment.fog_light_color = colors.horizon
	_place_light(to_sun, colors.light, weather.light_scale, flash)


func _place_light(to_sun: Vector3, color: Color, light_scale: float, flash: float) -> void:
	var sun_weight: float = smoothstep(_SUN_WEIGHT_RANGE.x, _SUN_WEIGHT_RANGE.y, to_sun.y)
	var moon_weight: float = 1.0 - smoothstep(_MOON_WEIGHT_RANGE.x, _MOON_WEIGHT_RANGE.y, to_sun.y)
	var to_light: Vector3 = to_sun if to_sun.y > -0.01 else -to_sun
	_sun.global_transform.basis = Basis.looking_at(-to_light, Vector3.UP)
	_sun.light_color = color
	_sun.light_energy = (SkyPalette.SUN_ENERGY * sun_weight + SkyPalette.MOON_ENERGY * moon_weight) * light_scale \
		+ flash * _FLASH_LIGHT
	if not (_sun.shadow_enabled and RenderingServer.get_current_rendering_method() == "gl_compatibility"):
		_sun.light_energy *= _SINGLE_PASS_SCALE
