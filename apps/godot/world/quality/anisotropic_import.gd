@tool
## Import script of the street models. Their textures repeat across long stretches of ground and wall that the visitor
## sees at a grazing angle, where plain mipmaps turn them blurry and noisy; every imported material is switched to
## anisotropic filtering, whose level is set by the project setting
## [code]rendering/textures/default_filters/anisotropic_filtering_level[/code].
extends EditorScenePostImport


func _post_import(scene: Node) -> Object:
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for surface: int in mesh.get_surface_count():
			var material: BaseMaterial3D = mesh.surface_get_material(surface) as BaseMaterial3D
			if material != null:
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return scene
