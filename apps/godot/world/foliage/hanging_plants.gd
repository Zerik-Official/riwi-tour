@tool
## Copies of a hanging plant whose strands swing in the draught of the corridor, more the lower they hang.
##
## The leaves are the surfaces of the prop whose material comes from Blender as [code]Leaf*[/code].
class_name HangingPlants
extends PropField

const _SHADER: Shader = preload("res://world/foliage/hanging_sway.gdshader")
const _LEAF_PREFIX: String = "Leaf"


func _ready() -> void:
	super()
	for field: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", true, false):
		field.multimesh.mesh = _swaying(field.multimesh.mesh)


func _swaying(source: Mesh) -> Mesh:
	var mesh: Mesh = source.duplicate()
	for surface: int in mesh.get_surface_count():
		var leaf: BaseMaterial3D = mesh.surface_get_material(surface) as BaseMaterial3D
		if leaf == null or not leaf.resource_name.begins_with(_LEAF_PREFIX):
			continue
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _SHADER
		material.set_shader_parameter(&"albedo", leaf.albedo_color)
		material.set_shader_parameter(&"roughness", leaf.roughness)
		mesh.surface_set_material(surface, material)
	return mesh
