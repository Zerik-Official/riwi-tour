@tool
extends McpTestSuite

var _field: PropField = null


func suite_name() -> String:
	return "prop_field"


func teardown() -> void:
	if _field != null:
		_field.free()
		_field = null


func _prop() -> PackedScene:
	var root: Node3D = Node3D.new()
	root.name = "Prop"
	for i: int in 2:
		var mesh: MeshInstance3D = MeshInstance3D.new()
		mesh.name = "Part%d" % i
		mesh.mesh = BoxMesh.new()
		mesh.position = Vector3(0.0, 0.5 + i, 0.0)
		root.add_child(mesh)
		mesh.owner = root
	var scene: PackedScene = PackedScene.new()
	scene.pack(root)
	root.free()
	return scene


func _transforms() -> Array[Transform3D]:
	var list: Array[Transform3D] = []
	for i: int in 3:
		list.append(Transform3D(Basis.from_scale(Vector3(2.0, 1.0, 3.0)), Vector3(i * 5.0, 0.0, 0.0)))
	return list


func _make(solid: bool) -> PropField:
	_field = PropField.new()
	_field.prop = _prop()
	_field.transforms = _transforms()
	_field.solid = solid
	_field._ready()
	return _field


func test_one_multimesh_per_mesh_with_every_copy() -> void:
	var field: PropField = _make(false)
	var multimeshes: Array[Node] = field.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D)
	assert_eq(multimeshes.size(), 2)
	for node: Node in multimeshes:
		assert_eq((node as MultiMeshInstance3D).multimesh.instance_count, 3)


func test_each_copy_keeps_its_place_and_the_mesh_offset() -> void:
	var field: PropField = _make(false)
	var multimesh: MultiMesh = (field.get_child(1) as MultiMeshInstance3D).multimesh
	var placed: Transform3D = multimesh.get_instance_transform(2)
	assert_eq(placed.origin, Vector3(10.0, 1.5, 0.0))
	assert_eq(placed.basis.get_scale(), Vector3(2.0, 1.0, 3.0))


func test_bounds_cover_both_meshes() -> void:
	var field: PropField = _make(false)
	assert_eq(field.bounds.position, Vector3(-0.5, 0.0, -0.5))
	assert_eq(field.bounds.size, Vector3(1.0, 2.0, 1.0))


func test_solid_adds_a_box_per_copy_sized_by_its_scale() -> void:
	var field: PropField = _make(true)
	var body: StaticBody3D = field.get_node("Colliders")
	assert_eq(body.get_child_count(), 3)
	var shape: BoxShape3D = (body.get_child(0) as CollisionShape3D).shape
	assert_eq(shape.size, Vector3(2.0, 2.0, 3.0))


func test_not_solid_adds_no_colliders() -> void:
	var field: PropField = _make(false)
	assert_false(field.has_node("Colliders"))


func test_nothing_is_built_without_a_prop() -> void:
	_field = PropField.new()
	_field.transforms = _transforms()
	_field._ready()
	assert_eq(_field.get_child_count(), 0)


func test_a_piece_draws_only_the_mesh_with_that_name() -> void:
	_field = PropField.new()
	_field.prop = _prop()
	_field.piece = "Part1"
	_field.transforms = _transforms()
	_field._ready()
	assert_eq(_field.find_children("*", "MultiMeshInstance3D", true, false).size(), 1)
	assert_true(is_equal_approx(_field.bounds.get_center().y, 1.5))


func test_the_copies_cast_no_shadow() -> void:
	_make(false)
	for node: Node in _field.find_children("*", "MultiMeshInstance3D", true, false):
		assert_eq((node as GeometryInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
