@tool
extends McpTestSuite

var _root: Node3D = null
var _tree: MeshInstance3D = null
var _wall: MeshInstance3D = null


func suite_name() -> String:
	return "foliage_wind"


func setup() -> void:
	_root = Node3D.new()
	_tree = _mesh("Props_0_0", ["foliage__raw", "bark__raw"])
	_wall = _mesh("ExteriorNW", ["concrete__raw"])
	_root.add_child(_tree)
	_root.add_child(_wall)
	(Engine.get_main_loop() as SceneTree).root.add_child(_root)
	FoliageWind.apply(_root)


func teardown() -> void:
	_root.free()
	_root = null


func _mesh(mesh_name: String, material_names: Array[String]) -> MeshInstance3D:
	var mesh: ArrayMesh = ArrayMesh.new()
	for material_name: String in material_names:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.UP, Vector3.RIGHT])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.resource_name = material_name
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = mesh
	return instance


func _notifier(instance: MeshInstance3D) -> VisibleOnScreenNotifier3D:
	return instance.get_node_or_null(^"FoliageWindNotifier") as VisibleOnScreenNotifier3D


func test_only_meshes_with_foliage_get_a_notifier() -> void:
	assert_true(_notifier(_tree) != null)
	assert_true(_notifier(_wall) == null)


func test_crowns_stay_still_until_they_reach_the_screen() -> void:
	assert_false(FoliageWind.is_swaying(_tree))


func test_crowns_sway_while_on_screen_and_stop_when_they_leave() -> void:
	_notifier(_tree).screen_entered.emit()
	assert_true(_tree.get_surface_override_material(0) is ShaderMaterial)
	assert_true(_tree.get_surface_override_material(1) == null)
	_notifier(_tree).screen_exited.emit()
	assert_false(FoliageWind.is_swaying(_tree))


func test_applying_twice_keeps_one_notifier() -> void:
	FoliageWind.apply(_root)
	var count: int = 0
	for child: Node in _tree.get_children():
		if child is VisibleOnScreenNotifier3D:
			count += 1
	assert_eq(count, 1)
