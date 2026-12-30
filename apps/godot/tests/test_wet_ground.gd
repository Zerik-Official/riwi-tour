@tool
extends McpTestSuite

var _ground: WetGround = null


func suite_name() -> String:
	return "wet_ground"


func setup() -> void:
	_ground = WetGround.new()


func teardown() -> void:
	_ground.free()


func _make_street(material_name: String) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.resource_name = material_name
	material.albedo_color = Color(0.5, 0.5, 0.5)
	material.roughness = 0.9
	var mesh: PlaneMesh = PlaneMesh.new()
	mesh.material = material
	var street: MeshInstance3D = MeshInstance3D.new()
	street.mesh = mesh
	return street


func test_only_the_rain_wets_the_ground_and_more_rain_wets_it_more() -> void:
	assert_eq(WetGround.wetness_for(0.0), 0.0)
	assert_gt(WetGround.wetness_for(1.0), WetGround.wetness_for(0.3))
	assert_gt(WetGround.wetness_for(0.3), 0.0)


func test_a_street_added_twice_dries_to_its_own_colour() -> void:
	var model: Node3D = Node3D.new()
	var street: MeshInstance3D = _make_street("paint__raw")
	model.add_child(street)
	var material: StandardMaterial3D = street.mesh.surface_get_material(0)
	_ground.add_model(model)
	_ground._wetness = 1.0
	_ground._show()
	assert_true(material.albedo_color.r < 0.5 and material.roughness < 0.9)
	_ground.add_model(model)
	_ground._wetness = 0.0
	_ground._show()
	assert_true(is_equal_approx(material.albedo_color.r, 0.5) and is_equal_approx(material.roughness, 0.9))
	model.free()


func test_the_interface_grows_on_a_phone_and_not_on_a_computer() -> void:
	var layout: Vector2i = Vector2i(1152, 648)
	assert_eq(TouchScale.factor_for(Vector2i(1920, 1080), layout, 1.0), 1.0)
	assert_gt(TouchScale.factor_for(Vector2i(844, 390), layout, 1.0), 1.3)
	var upright: float = TouchScale.factor_for(Vector2i(585, 1266), layout, 1.5)
	assert_gt(1152.0 / upright, 459.0)
