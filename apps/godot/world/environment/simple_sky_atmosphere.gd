## Drives the sky of the medium and low tiers with plain colour values: a procedural gradient on medium and a flat
## colour on low. Nothing here reads the time on the GPU; the colours, the fog and the single directional light are
## recomputed on the CPU from the clock and the weather a few times per second.
class_name SimpleSkyAtmosphere
extends AtmosphereApplier

const _FOG_DENSITY_THRESHOLD: float = 0.0004
const _EXPONENTIAL_FOG_RATIO: float = 0.693
const _FLASH_AMBIENT: float = 1.0
const _FLASH_LIGHT: float = 1.4
const _SUN_WEIGHT_RANGE: Vector2 = Vector2(-0.02, 0.12)
const _MOON_WEIGHT_RANGE: Vector2 = Vector2(-0.12, 0.0)

var _environment: Environment
var _material: ProceduralSkyMaterial
var _sun: DirectionalLight3D


func _init(environment: Environment, sun: DirectionalLight3D) -> void:
	_environment = environment
	_sun = sun
	if environment.sky != null:
		_material = environment.sky.sky_material as ProceduralSkyMaterial


func apply(hours: float, sunrise: float, sunset: float, weather: WeatherProfile, flash: float) -> void:
	var colors: SkyColors = SkyPalette.at(hours, sunrise, sunset).weathered(weather.overcast, weather.darkness, flash)
	_paint_sky(colors)
	_environment.ambient_light_color = colors.ambient
	_environment.ambient_light_energy = SkyPalette.ambient_energy_at(hours, sunrise, sunset) * weather.ambient_scale \
		+ flash * _FLASH_AMBIENT
	_environment.fog_enabled = weather.fog_density > _FOG_DENSITY_THRESHOLD
	if _environment.fog_enabled:
		_environment.fog_density = weather.fog_density * _EXPONENTIAL_FOG_RATIO
		_environment.fog_light_color = colors.horizon if _material != null else colors.flat
	_place_light(SunPath.direction_to_sun(hours, sunrise, sunset), colors.light, weather.light_scale, flash)


func _paint_sky(colors: SkyColors) -> void:
	if _material == null:
		_environment.background_color = colors.flat
		return
	_material.sky_top_color = colors.top
	_material.sky_horizon_color = colors.horizon
	_material.ground_horizon_color = colors.horizon
	_material.ground_bottom_color = colors.ground


func _place_light(to_sun: Vector3, color: Color, light_scale: float, flash: float) -> void:
	var sun_weight: float = smoothstep(_SUN_WEIGHT_RANGE.x, _SUN_WEIGHT_RANGE.y, to_sun.y)
	var moon_weight: float = 1.0 - smoothstep(_MOON_WEIGHT_RANGE.x, _MOON_WEIGHT_RANGE.y, to_sun.y)
	var to_light: Vector3 = to_sun if to_sun.y > -0.01 else -to_sun
	_sun.global_transform.basis = Basis.looking_at(-to_light, Vector3.UP)
	_sun.light_color = color
	_sun.light_energy = (SkyPalette.SUN_ENERGY * sun_weight + SkyPalette.MOON_ENERGY * moon_weight) * light_scale \
		+ flash * _FLASH_LIGHT
