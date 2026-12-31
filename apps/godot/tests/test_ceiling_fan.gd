@tool
extends McpTestSuite


func suite_name() -> String:
	return "ceiling_fan"


func test_only_the_blades_turn() -> void:
	var fan: CeilingFan = CeilingFan.new()
	var blades: Node3D = Node3D.new()
	blades.name = "Blades"
	fan.add_child(blades)
	fan._blades = blades
	fan.turns_per_second = 1.0
	fan._process(0.25)
	assert_true(is_equal_approx(absf(blades.rotation.y), PI * 0.5))
	assert_true(fan.rotation.is_zero_approx())
	fan.free()


func test_the_model_has_blades() -> void:
	var model: Node = (load("res://world/exterior/upper/models/ceiling_fan.glb") as PackedScene).instantiate()
	assert_true(model.get_node_or_null(^"Blades") is Node3D)
	model.free()
