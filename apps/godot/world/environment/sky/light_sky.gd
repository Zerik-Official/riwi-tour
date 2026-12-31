## Sky of the medium and low tiers: a gradient with the sun, clouds and stars, painted by [SimpleSkyAtmosphere] from the
## clock and the weather.
class_name LightSky
extends MeshInstance3D

const _SHADER: Shader = preload("res://world/environment/sky/light_sky.gdshader")
const _NOISE: Texture2D = preload("res://world/environment/sky/cloud_noise.png")
const _CLEAR_CLOUDS: float = 0.22
const _FULL_CLOUDS: float = 0.95
const _CLOUD_WHITE: float = 0.8
const _NIGHT_CLOUD_LIGHT: float = 0.55
const _DRIFT_PER_SECOND: Vector2 = Vector2(0.0011, 0.0004)
## Box that keeps the sky in view wherever the camera is.
const _EVERYWHERE: AABB = AABB(Vector3.ONE * -10000.0, Vector3.ONE * 20000.0)

var _material: ShaderMaterial = ShaderMaterial.new()
var _drift: Vector2 = Vector2.ZERO


func _init() -> void:
	name = "LightSky"
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radial_segments = 24
	sphere.rings = 12
	mesh = sphere
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = _EVERYWHERE
	_material.shader = _SHADER
	_material.render_priority = Material.RENDER_PRIORITY_MIN
	_material.set_shader_parameter(&"noise", _NOISE)
	material_override = _material


func _process(delta: float) -> void:
	_drift = (_drift + _DRIFT_PER_SECOND * delta).posmod(10.0)
	_material.set_shader_parameter(&"drift", _drift)


## Paints the sky with [param colors], the direction [param to_sun], the cloud over the clear day in
## [param cloud_cover] and the share of [param daylight], all but the direction from 0 to 1.
func paint(colors: SkyColors, to_sun: Vector3, cloud_cover: float, daylight: float) -> void:
	_material.set_shader_parameter(&"top_color", colors.top)
	_material.set_shader_parameter(&"horizon_color", colors.horizon)
	_material.set_shader_parameter(&"ground_color", colors.ground)
	_material.set_shader_parameter(&"sun_color", colors.light)
	_material.set_shader_parameter(&"to_sun", to_sun)
	_material.set_shader_parameter(&"cloud_cover", lerpf(_CLEAR_CLOUDS, _FULL_CLOUDS, cloud_cover))
	_material.set_shader_parameter(&"cloud_light", lerpf(_NIGHT_CLOUD_LIGHT, clampf(colors.horizon.get_luminance() * 1.25, 0.0, 1.0), daylight))
	_material.set_shader_parameter(&"cloud_white", _CLOUD_WHITE * daylight)
	_material.set_shader_parameter(&"stars", (1.0 - daylight) * (1.0 - cloud_cover))
