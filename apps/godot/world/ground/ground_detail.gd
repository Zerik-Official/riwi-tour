## Puts the streets and the sidewalks of an imported model under [code]ground_detail.gdshader[/code], which hides the
## repetition of their textures and gives them relief under the sun. The ground surfaces are the ones whose material comes
## from Blender with one of the names in [constant _GROUNDS]; their texture, colour and roughness carry over.
class_name GroundDetail
extends RefCounted

const _SHADER: Shader = preload("res://world/ground/ground_detail.gdshader")
## Names of the ground materials and the mean linear brightness of their textures.
const _GROUNDS: Dictionary[String, float] = {"road_concrete__raw": 0.18, "pavers__raw": 0.22}


## Replaces the ground materials of every mesh under [param root]. Meshes sharing a material share its replacement.
static func apply(root: Node) -> void:
	var detailed: Dictionary[Material, ShaderMaterial] = {}
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh_instance.mesh.get_surface_count():
			var source: BaseMaterial3D = mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if source == null or not _GROUNDS.has(source.resource_name):
				continue
			if not detailed.has(source):
				detailed[source] = _detailed_material(source)
			mesh_instance.set_surface_override_material(surface, detailed[source])


static func _detailed_material(source: BaseMaterial3D) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	material.set_shader_parameter(&"albedo_texture", source.albedo_texture)
	material.set_shader_parameter(&"albedo", source.albedo_color)
	material.set_shader_parameter(&"roughness", source.roughness)
	material.set_shader_parameter(&"mean_brightness", _GROUNDS[source.resource_name])
	return material
