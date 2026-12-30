## Drops of rain breaking on whatever the sky reaches in front of the camera: the street, the steps, the roof of a car. The
## place of each one is found with a ray that falls from above, so nothing splashes under a roof.
class_name RainSplashes
extends MultiMeshInstance3D

const _SHADER: Shader = preload("res://world/environment/rain_splash.gdshader")
const _LIFE_SECONDS: float = 0.34
const _REACH: Vector2 = Vector2(0.7, 12.0)
const _HALF_VIEW: float = deg_to_rad(65.0)
const _RAY_ABOVE: float = 22.0
const _RAY_BELOW: float = 12.0
const _LIFT: float = 0.012
const _RING_SIZE: float = 0.15
const _CROWN_SIZE: float = 0.1
const _COLOR: Color = Color(0.8, 0.88, 1.0, 0.6)
const _HIDDEN: Transform3D = Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

## How heavy the rain is, from 0 to 1: the share of the splashes that are seen.
var intensity: float = 0.0:
	set(value):
		intensity = value
		visible = value > 0.01
		set_physics_process(visible)

var _material: ShaderMaterial = ShaderMaterial.new()
var _turn: float = 0.0
var _last: int = 0


## Creates [param count] splashes, that take turns.
func _init(count: int) -> void:
	name = "Splashes"
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)
	_material.shader = _SHADER
	_material.set_shader_parameter(&"splash_color", _COLOR)
	_material.set_shader_parameter(&"instances", float(count))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _splash_mesh()
	multimesh.instance_count = count
	for index: int in count:
		multimesh.set_instance_transform(index, _HIDDEN)
	intensity = 0.0


func _physics_process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	_turn = fposmod(_turn + delta / _LIFE_SECONDS, 1.0)
	_material.set_shader_parameter(&"turn", _turn)
	var current: int = int(_turn * multimesh.instance_count)
	while _last != current:
		_last = (_last + 1) % multimesh.instance_count
		multimesh.set_instance_transform(_last, _fall(camera))


func _fall(camera: Camera3D) -> Transform3D:
	if randf() > intensity:
		return _HIDDEN
	var forward: Vector3 = -camera.global_basis.z
	var angle: float = atan2(forward.x, forward.z) + randf_range(-_HALF_VIEW, _HALF_VIEW)
	var over: Vector3 = camera.global_position + Vector3(sin(angle), 0.0, cos(angle)) * randf_range(_REACH.x, _REACH.y)
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		over + Vector3.UP * _RAY_ABOVE, over + Vector3.DOWN * _RAY_BELOW)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return _HIDDEN
	return Transform3D(Basis.IDENTITY, (hit["position"] as Vector3) + Vector3.UP * _LIFT)


func _splash_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: float = _RING_SIZE * 0.5
	_add_quad(tool, Color.BLACK, [Vector3(-ring, 0, -ring), Vector3(ring, 0, -ring), Vector3(ring, 0, ring), Vector3(-ring, 0, ring)])
	var side: float = _CROWN_SIZE * 0.5
	_add_quad(tool, Color.RED, [Vector3(-side, _CROWN_SIZE, 0), Vector3(side, _CROWN_SIZE, 0), Vector3(side, 0, 0), Vector3(-side, 0, 0)])
	tool.set_material(_material)
	return tool.commit()


func _add_quad(tool: SurfaceTool, color: Color, corners: Array[Vector3]) -> void:
	var uvs: Array[Vector2] = [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(color)
		tool.set_uv(uvs[index])
		tool.add_vertex(corners[index])
