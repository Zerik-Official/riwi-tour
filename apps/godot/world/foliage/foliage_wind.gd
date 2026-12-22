## Puts the street tree foliage of an imported model under [code]foliage_wind.gdshader[/code], so the crowns sway.
## The foliage surfaces are the ones whose material comes from Blender as [code]foliage__raw[/code]; their texture,
## colour and roughness carry over.
class_name FoliageWind
extends RefCounted

const _SHADER: Shader = preload("res://world/foliage/foliage_wind.gdshader")
const _MATERIAL_PREFIX: String = "foliage"


## Overrides every foliage surface under [param root] with one swaying material per source material.
static func apply(root: Node) -> void:
	var swaying: Dictionary[Material, ShaderMaterial] = {}
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh_instance.mesh.get_surface_count():
			var source: BaseMaterial3D = mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if source == null or not source.resource_name.begins_with(_MATERIAL_PREFIX):
				continue
			if not swaying.has(source):
				swaying[source] = _swaying_material(source)
			mesh_instance.set_surface_override_material(surface, swaying[source])


static func _swaying_material(source: BaseMaterial3D) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	material.set_shader_parameter(&"albedo_texture", source.albedo_texture)
	material.set_shader_parameter(&"albedo", source.albedo_color)
	material.set_shader_parameter(&"roughness", source.roughness)
	return material
