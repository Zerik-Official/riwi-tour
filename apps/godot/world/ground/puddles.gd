## Sheet of water a little over the asphalt, that follows the camera and only shows in the hollows of the streets, where
## it makes the puddles. It is not drawn while the ground is dry.
class_name Puddles
extends MeshInstance3D

const _SKY_SHADER: String = "res://world/ground/puddles.gdshader"
const _MIRROR_SHADER: String = "res://world/ground/puddles_mirror.gdshader"
## Over the paint of the streets and under the kerbs.
const _HEIGHT: float = 0.026
const _SIDE: float = 90.0
## Still water mirrors the sky brighter than damp asphalt.
const _SKY_GLOW: float = 1.7
## From this height the puddles are too far to be seen.
const _HIGHEST_CAMERA: float = 30.0

var _material: ShaderMaterial = ShaderMaterial.new()
var _wetness: float = 0.0


## Creates the water, that mirrors the street and not only the sky when [param mirrors_street].
func _init(mirrors_street: bool) -> void:
	name = "Puddles"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = load(_MIRROR_SHADER if mirrors_street else _SKY_SHADER)
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2(_SIDE, _SIDE)
	sheet.material = _material
	mesh = sheet
	visible = false


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	visible = _wetness > 0.01 and camera.global_position.y < _HIGHEST_CAMERA
	global_position = Vector3(camera.global_position.x, _HEIGHT, camera.global_position.z)


## Shows the water that [param wetness] leaves, from 0 to 1, under a [param rain] from 0 to 1 and a sky of
## [param sky_tint].
func show_water(wetness: float, rain: float, sky_tint: Vector3) -> void:
	_wetness = wetness
	_material.set_shader_parameter(&"wetness", wetness)
	_material.set_shader_parameter(&"rain", rain)
	_material.set_shader_parameter(&"sky_tint", sky_tint * _SKY_GLOW)
