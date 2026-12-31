## Checks how the partner board tells the white logos apart and what it shows before the backend answers.
@tool
extends McpTestSuite

const LiveScene: GDScript = preload("res://tests/live_scene.gd")
const _BOARD: String = "res://world/partner_wall/partner_wall.tscn"


func suite_name() -> String:
	return "partner_wall"


func test_white_logo_without_background_is_light() -> void:
	var image: Image = Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(8, 24, 48, 16), Color.WHITE)
	assert_true(PartnerWall.is_light_logo(image), "A white logo on nothing would not be seen on the wall")


func test_dark_logo_in_a_white_box_is_not_light() -> void:
	var image: Image = Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	image.fill(Color.WHITE)
	image.fill_rect(Rect2i(24, 28, 16, 8), Color.NAVY_BLUE)
	assert_false(PartnerWall.is_light_logo(image), "The white of a box is paper, not the logo")


func test_dark_logo_without_background_is_not_light() -> void:
	var image: Image = Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(8, 24, 48, 16), Color.NAVY_BLUE)
	assert_false(PartnerWall.is_light_logo(image), "A dark logo keeps its colours")


func test_the_board_starts_with_its_default_logos_and_bare_slots() -> void:
	var board: PartnerWall = LiveScene.instantiate(_BOARD) as PartnerWall
	(Engine.get_main_loop() as SceneTree).root.add_child(board)
	var shown: Array[bool] = []
	for slot: MeshInstance3D in board.get_node(^"Slots").get_children():
		shown.append((slot.material_override as ShaderMaterial).get_shader_parameter(&"has_logo"))
	board.free()
	assert_eq(shown.size(), 12)
	assert_eq(shown.count(true), 4, "Only the slots with a default logo print something")
