@tool
## Import script of the street models. Their textures repeat across long stretches of ground and wall that the visitor
## sees at a grazing angle, where plain mipmaps turn them blurry and noisy; every imported material is switched to
## anisotropic filtering, whose level is set by the project setting
## [code]rendering/textures/default_filters/anisotropic_filtering_level[/code]. Meshes with colours in their vertices, which carry the tint and
## the dirt of every face, get them applied: the glTF importer leaves them out of the first material of a file.
extends EditorScenePostImport


func _post_import(scene: Node) -> Object:
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: ArrayMesh = (node as MeshInstance3D).mesh as ArrayMesh
		for surface: int in mesh.get_surface_count():
			var material: BaseMaterial3D = mesh.surface_get_material(surface) as BaseMaterial3D
			if material != null:
				if mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR:
					material.vertex_color_use_as_albedo = true
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return scene
