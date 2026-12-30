@tool
extends McpTestSuite

var _desk: ReceptionDesk = null
var _logo_material: StandardMaterial3D = null
var _wood_material: StandardMaterial3D = null


func suite_name() -> String:
	return "reception_desk"


func setup() -> void:
	_logo_material = _material()
	_wood_material = _material()
	_desk = ReceptionDesk.new()
	var model: Node3D = Node3D.new()
	model.name = "Model"
	_desk.add_child(model)
	model.add_child(_mesh("Riwi_Reception_PurpleLogo", _logo_material))
	model.add_child(_mesh("Riwi_Reception_LightWood", _wood_material))
	(Engine.get_main_loop() as SceneTree).root.add_child(_desk)


func teardown() -> void:
	_desk.free()
	_desk = null


func _material() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.emission_enabled = true
	return material


func _mesh(mesh_name: String, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = mesh_name
	var box: BoxMesh = BoxMesh.new()
	box.material = material
	mesh.mesh = box
	return mesh


func test_only_the_logo_meshes_are_collected() -> void:
	assert_eq(_desk.logo_materials().size(), 1)


func test_the_logo_starts_lit() -> void:
	assert_true(_desk.logo_materials()[0].emission_enabled)


func test_toggling_switches_the_logo_off_and_on() -> void:
	_desk.toggle_logo()
	assert_false(_desk.logo_materials()[0].emission_enabled)
	_desk.toggle_logo()
	assert_true(_desk.logo_materials()[0].emission_enabled)


func test_switching_off_leaves_the_imported_materials_alone() -> void:
	_desk.logo_lit = false
	assert_true(_logo_material.emission_enabled)
	assert_true(_wood_material.emission_enabled)
