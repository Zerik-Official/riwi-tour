## Puts the street tree foliage of an imported model under [code]foliage_wind.gdshader[/code], so the crowns sway.
## The foliage surfaces are the ones whose material comes from Blender as [code]foliage__raw[/code], leaves
## modelled as solid pieces, or [code]foliage_card__raw[/code], sprays of leaves cut out of a texture; their texture, colour and roughness carry over.
##
## A crown only sways while its mesh is on screen: a [VisibleOnScreenNotifier3D] over the mesh swaps the swaying
## material in when the mesh enters the camera and gives the still imported one back when it leaves, so meshes out
## of sight, which still cast shadows, skip the wind.
class_name FoliageWind
extends RefCounted

const _SHADER: Shader = preload("res://world/foliage/foliage_wind.gdshader")
const _MATERIAL_PREFIX: String = "foliage"
const _LEAF_PREFIX: String = "foliage_card"
const _LIGHT_THROUGH: float = 0.45
const _NOTIFIER_NAME: StringName = &"FoliageWindNotifier"


## Gives every mesh under [param root] with foliage a notifier that makes its crowns sway while it is on screen.
## Meshes sharing a source material share one swaying material.
static func apply(root: Node) -> void:
	var swaying: Dictionary[Material, ShaderMaterial] = {}
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		var surfaces: Dictionary[int, ShaderMaterial] = {}
		for surface: int in mesh_instance.mesh.get_surface_count():
			var source: BaseMaterial3D = mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if source == null or not source.resource_name.begins_with(_MATERIAL_PREFIX):
				continue
			if not swaying.has(source):
				swaying[source] = _swaying_material(source)
			surfaces[surface] = swaying[source]
		if not surfaces.is_empty() and not mesh_instance.has_node(NodePath(_NOTIFIER_NAME)):
			_watch(mesh_instance, surfaces)


## Makes every mesh under [param root] with foliage sway all the time, as the repeated models of [StreetTrees], whose
## instances share one material.
static func sway(root: Node) -> void:
	var swaying: Dictionary[Material, ShaderMaterial] = {}
	for mesh_instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for surface: int in mesh_instance.mesh.get_surface_count():
			var source: BaseMaterial3D = mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if source == null or not source.resource_name.begins_with(_MATERIAL_PREFIX):
				continue
			if not swaying.has(source):
				swaying[source] = _swaying_material(source)
			mesh_instance.set_surface_override_material(surface, swaying[source])


## Whether the crowns of [param mesh_instance] are swaying now.
static func is_swaying(mesh_instance: MeshInstance3D) -> bool:
	for surface: int in mesh_instance.get_surface_override_material_count():
		if mesh_instance.get_surface_override_material(surface) is ShaderMaterial:
			return true
	return false


static func _watch(mesh_instance: MeshInstance3D, surfaces: Dictionary[int, ShaderMaterial]) -> void:
	var notifier: VisibleOnScreenNotifier3D = VisibleOnScreenNotifier3D.new()
	notifier.name = _NOTIFIER_NAME
	notifier.aabb = mesh_instance.get_aabb().grow(0.5)
	notifier.screen_entered.connect(_set_swaying.bind(mesh_instance, surfaces, true))
	notifier.screen_exited.connect(_set_swaying.bind(mesh_instance, surfaces, false))
	mesh_instance.add_child(notifier)


static func _set_swaying(mesh_instance: MeshInstance3D, surfaces: Dictionary[int, ShaderMaterial],
		on: bool) -> void:
	for surface: int in surfaces:
		mesh_instance.set_surface_override_material(surface, surfaces[surface] if on else null)


static func _swaying_material(source: BaseMaterial3D) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	material.set_shader_parameter(&"albedo_texture", source.albedo_texture)
	material.set_shader_parameter(&"albedo", source.albedo_color)
	material.set_shader_parameter(&"roughness", source.roughness)
	if source.resource_name.begins_with(_LEAF_PREFIX):
		material.set_shader_parameter(&"cut_out", true)
		material.set_shader_parameter(&"light_through", _LIGHT_THROUGH)
	return material
