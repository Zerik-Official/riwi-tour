## Water on the streets: under the rain the ground darkens, shines and fills with [Puddles] in a few seconds, and afterwards
## it dries little by little.
class_name WetGround
extends Node

const _DETAIL_SHADER: Shader = preload("res://world/ground/ground_detail.gdshader")
const _DAMP_MATERIALS: PackedStringArray = [
	"road_concrete__raw", "pavers__raw", "paint__raw", "sidewalk__raw", "concrete__raw", "soil__raw",
]
const _FILL_SECONDS: float = 14.0
const _DRY_SECONDS: float = 75.0
## Water left by the lightest rain.
const _DRIZZLE_WETNESS: float = 0.45
## Overcast sky mirrored by the water at noon and at midnight.
const _DAY_SKY: Vector3 = Vector3(0.5, 0.54, 0.58)
const _NIGHT_SKY: Vector3 = Vector3(0.018, 0.02, 0.028)
const _DAMP_SHADE: float = 0.62
const _DAMP_ROUGHNESS: float = 0.35

var _environment: EnvironmentSync
var _puddles: Puddles
var _detailed: Array[ShaderMaterial] = []
var _damp: Dictionary[BaseMaterial3D, Vector4] = {}
var _wetness: float = -1.0
var _rain: float = 0.0
var _night: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	var target: float = wetness_for(_environment.rain_level)
	var seconds: float = _FILL_SECONDS if target > _wetness else _DRY_SECONDS
	var next: float = target if _wetness < 0.0 else move_toward(_wetness, target, delta / seconds)
	var night: float = _environment.night_level
	if is_equal_approx(next, _wetness) and is_equal_approx(_rain, _environment.rain_level) and is_equal_approx(night, _night):
		return
	_wetness = next
	_night = night
	_rain = _environment.rain_level
	_show()


## Starts following the rain of [param environment], with the puddles that [param quality] allows. The streets start as wet
## as the weather of that moment leaves them.
func start(environment: EnvironmentSync, quality: RenderQuality) -> void:
	_environment = environment
	if quality.puddles():
		_puddles = Puddles.new(quality.local_reflections())
		add_child(_puddles)
	set_process(true)


## Adds the streets of [param model].
func add_model(model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh_instance.mesh.get_surface_count():
			_add_material(mesh_instance.get_active_material(surface))
	_show()


## Water on the ground, from 0 to 1, that a [param rain] from 0 to 1 ends up leaving.
static func wetness_for(rain: float) -> float:
	return 0.0 if rain <= 0.01 else lerpf(_DRIZZLE_WETNESS, 1.0, rain)


func _add_material(material: Material) -> void:
	var detailed: ShaderMaterial = material as ShaderMaterial
	var plain: BaseMaterial3D = material as BaseMaterial3D
	if detailed != null and detailed.shader == _DETAIL_SHADER and not _detailed.has(detailed):
		_detailed.append(detailed)
	elif plain != null and plain.resource_name in _DAMP_MATERIALS and not _damp.has(plain):
		var color: Color = plain.albedo_color
		_damp[plain] = Vector4(color.r, color.g, color.b, plain.roughness)


func _show() -> void:
	var wetness: float = maxf(_wetness, 0.0)
	var sky_tint: Vector3 = _DAY_SKY.lerp(_NIGHT_SKY, _night)
	if _puddles != null:
		_puddles.show_water(wetness, _rain, sky_tint)
	for material: ShaderMaterial in _detailed:
		material.set_shader_parameter(&"wetness", wetness)
		material.set_shader_parameter(&"sky_tint", sky_tint)
	var shade: float = lerpf(1.0, _DAMP_SHADE, wetness)
	for material: BaseMaterial3D in _damp:
		var dry: Vector4 = _damp[material]
		material.albedo_color = Color(dry.x * shade, dry.y * shade, dry.z * shade, material.albedo_color.a)
		material.roughness = lerpf(dry.w, minf(dry.w, _DAMP_ROUGHNESS), wetness)
