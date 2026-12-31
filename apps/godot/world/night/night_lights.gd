## Lights of the streets, which turn on at dusk and in the dark of a storm.
##
## Every street lamp of the models is an empty node named [code]StreetLamp*[/code] under its luminaire. At night its lit
## face glows and it lays a pool of light on the ground at any distance, both plain surfaces that cost almost nothing on
## any device. The lamps nearest to the camera also get one of a few real lights without shadows, as many as the quality
## tier allows: the streets are few large meshes, and a phone draws eight lights on each at most. A real light takes over
## from the pool little by little, so no lamp goes out while the visitor walks. The glass blocks of the facades shine from inside, and every node of the group [constant GROUP] receives the
## level through its [code]set_night_level[/code], such as [LitSign].
class_name NightLights
extends Node3D

## Group of the nodes that light up at night on their own.
const GROUP: StringName = &"night_lit"

const _MARKER_PATTERN: String = "StreetLamp*"
const _LAMP_COLOR: Color = Color(1.0, 0.92, 0.8)
const _GLOWING: Dictionary[String, float] = {"streetlamp": 5.0, "glass_block": 0.55}
const _GLOW_COLORS: Dictionary[String, Color] = {"streetlamp": _LAMP_COLOR, "glass_block": Color(0.93, 0.97, 1.0)}
const _POOL_SIZE: float = 17.0
const _POOL_HEIGHT: float = 0.19
const _POOL_STRENGTH: float = 0.5
const _HALO_SIZE: float = 3.2
const _HALO_STRENGTH: float = 0.5
const _LIGHT_ENERGY: float = 7.0
const _LIGHT_RANGE: float = 19.0
const _LIGHT_ANGLE: float = 64.0
## Distance from the camera where the last real light ends, and the share of it where a light starts to fade.
const _LIGHT_REACH: float = 70.0
const _FADE_START: float = 0.65
const _ASSIGN_SECONDS: float = 0.1

var _level: float = -1.0
var _markers: Array[Node3D] = []
var _lights: Array[SpotLight3D] = []
var _pools: Dictionary[Node3D, StandardMaterial3D] = {}
var _pool_mesh: QuadMesh
var _halo_mesh: QuadMesh
var _glowing: Dictionary[Material, BaseMaterial3D] = {}
var _until_assign: float = 0.0

## How far the lights are on, from 0 by day to 1 at night.
var level: float:
	get:
		return maxf(_level, 0.0)

## Street lamps of the models that are loaded now.
var lamp_count: int:
	get:
		return _markers.size()


func _process(delta: float) -> void:
	_until_assign -= delta
	if _until_assign > 0.0:
		return
	_until_assign = _ASSIGN_SECONDS
	_forget_freed_lamps()
	_assign_lights()


## Creates the real lights allowed by [param quality].
func start(quality: RenderQuality) -> void:
	_pool_mesh = _glow_quad(_POOL_SIZE, false)
	_halo_mesh = _glow_quad(_HALO_SIZE, true)
	for i: int in quality.street_lights():
		_lights.append(_create_light())
	set_level(0.0)


## Takes the street lamps and the glowing surfaces of [param model]; they are let go when the model is freed.
func add_model(model: Node3D) -> void:
	for marker: Node3D in model.find_children(_MARKER_PATTERN, "Node3D", true, false):
		_markers.append(marker)
		_dress_lamp(marker)
	for mesh_instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_share_glow(mesh_instance)
	_apply()


## Turns the lights to [param value], from 0 by day to 1 at night.
func set_level(value: float) -> void:
	var clamped: float = clampf(value, 0.0, 1.0)
	if is_equal_approx(clamped, _level):
		return
	_level = clamped
	_apply()


func _apply() -> void:
	(_halo_mesh.material as StandardMaterial3D).albedo_color = _glow_color(_HALO_STRENGTH * level)
	for source: Material in _glowing:
		_glowing[source].emission_energy_multiplier = _glow_strength(source) * level
	for marker: Node3D in _markers:
		if is_instance_valid(marker):
			marker.visible = level > 0.0
	_assign_lights()
	if is_inside_tree():
		get_tree().call_group(GROUP, &"set_night_level", level)


func _assign_lights() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null or level <= 0.0:
		for light: SpotLight3D in _lights:
			light.visible = false
		return
	var eye: Vector3 = camera.global_position
	var nearest: Array[Node3D] = _markers.duplicate()
	nearest.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(eye) < b.global_position.distance_squared_to(eye))
	# A light has to be out when its lamp stops being one of the nearest, so it can move to another unnoticed.
	var reach: float = _LIGHT_REACH
	if nearest.size() > _lights.size():
		reach = minf(reach, nearest[_lights.size()].global_position.distance_to(eye))
	for i: int in maxi(nearest.size(), _lights.size()):
		var share: float = 0.0
		if i < nearest.size() and i < _lights.size():
			share = 1.0 - smoothstep(reach * _FADE_START, reach, nearest[i].global_position.distance_to(eye))
		if i < nearest.size():
			_pools[nearest[i]].albedo_color = _glow_color(_POOL_STRENGTH * level * (1.0 - share))
		if i < _lights.size():
			_lights[i].visible = share > 0.0
			if share > 0.0:
				_lights[i].global_position = nearest[i].global_position
				_lights[i].light_energy = _LIGHT_ENERGY * level * share


func _forget_freed_lamps() -> void:
	_markers = _markers.filter(func(marker: Variant) -> bool: return is_instance_valid(marker))
	for marker: Variant in _pools.keys():
		if not is_instance_valid(marker):
			_pools.erase(marker)


func _dress_lamp(marker: Node3D) -> void:
	var pool: MeshInstance3D = MeshInstance3D.new()
	pool.mesh = _pool_mesh
	pool.rotation.x = -PI * 0.5
	pool.position.y = _POOL_HEIGHT - marker.position.y
	_pools[marker] = _pool_mesh.material.duplicate()
	pool.material_override = _pools[marker]
	var halo: MeshInstance3D = MeshInstance3D.new()
	halo.mesh = _halo_mesh
	for part: MeshInstance3D in [pool, halo]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(part)


func _share_glow(mesh_instance: MeshInstance3D) -> void:
	for surface: int in mesh_instance.mesh.get_surface_count():
		var source: BaseMaterial3D = mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
		if source == null or _glow_strength(source) == 0.0:
			continue
		if not _glowing.has(source):
			var glowing: BaseMaterial3D = source.duplicate()
			glowing.emission_enabled = true
			glowing.emission = _GLOW_COLORS[_glow_name(source)]
			glowing.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			glowing.emission_texture = source.albedo_texture
			_glowing[source] = glowing
		mesh_instance.set_surface_override_material(surface, _glowing[source])


func _glow_color(strength: float) -> Color:
	return Color(_LAMP_COLOR.r * strength, _LAMP_COLOR.g * strength, _LAMP_COLOR.b * strength)


func _glow_name(material: Material) -> String:
	return material.resource_name.get_slice("__", 0)


func _glow_strength(material: Material) -> float:
	return _GLOWING.get(_glow_name(material), 0.0)


func _create_light() -> SpotLight3D:
	var light: SpotLight3D = SpotLight3D.new()
	light.light_color = _LAMP_COLOR
	light.spot_range = _LIGHT_RANGE
	light.spot_angle = _LIGHT_ANGLE
	light.spot_angle_attenuation = 0.7
	light.spot_attenuation = 0.8
	light.rotation.x = -PI * 0.5
	light.visible = false
	add_child(light)
	return light


func _glow_quad(size: float, is_billboard: bool) -> QuadMesh:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(0.55, 0.55, 0.55), Color(0.13, 0.13, 0.13), Color.BLACK])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 128
	texture.height = 128
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = texture
	material.disable_fog = true
	if is_billboard:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2.ONE * size
	mesh.material = material
	return mesh
