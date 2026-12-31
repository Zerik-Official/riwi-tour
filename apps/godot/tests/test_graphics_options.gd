## Checks the graphics that the visitor changes while the experience runs and how they are kept.
@tool
extends McpTestSuite

const _KEYS: PackedStringArray = [
	GraphicsOptions.SCALE_KEY, GraphicsOptions.SHADOWS_KEY, GraphicsOptions.COUNTER_KEY,
]

var _storage: BrowserStorage
var _saved: Dictionary[String, String] = {}


func suite_name() -> String:
	return "graphics_options"


func setup() -> void:
	_storage = BrowserStorage.new()
	for key: String in _KEYS:
		_saved[key] = _storage.get_item(key)
		_storage.remove_item(key)


func teardown() -> void:
	for key: String in _KEYS:
		if _saved[key].is_empty():
			_storage.remove_item(key)
		else:
			_storage.set_item(key, _saved[key])


func test_every_scale_is_kept() -> void:
	for scale: float in GraphicsOptions.SCALES:
		GraphicsOptions.new(_storage).scale = scale
		assert_eq(GraphicsOptions.new(_storage).scale, scale)


func test_a_phone_draws_the_world_near_720_pixels() -> void:
	assert_eq(GraphicsOptions.scale_for(1080.0), 0.67)
	assert_eq(GraphicsOptions.scale_for(1440.0), 0.5)
	assert_eq(GraphicsOptions.scale_for(720.0), 1.0)


func test_the_shadows_follow_the_quality_until_the_visitor_decides() -> void:
	var options: GraphicsOptions = GraphicsOptions.new(_storage)
	assert_true(options.shadows(true))
	assert_false(options.shadows(false))
	options.set_shadows(false)
	assert_false(GraphicsOptions.new(_storage).shadows(true))


func test_the_counter_starts_hidden_and_remembers_its_place() -> void:
	var options: GraphicsOptions = GraphicsOptions.new(_storage)
	assert_eq(options.counter_place, &"")
	options.set_counter_visible(true)
	assert_true(options.counter_place in GraphicsOptions.PLACES)
	options.counter_place = &"bottom_right"
	assert_eq(GraphicsOptions.new(_storage).counter_place, &"bottom_right")


func test_the_sun_leaves_the_rooms_out_without_shadows() -> void:
	var room: Node3D = Node3D.new()
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	room.add_child(floor_mesh)
	RoomLighting.mark_indoors(room)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	RoomLighting.limit_sun(sun)
	assert_eq(sun.light_cull_mask & floor_mesh.layers, 0)
	sun.shadow_enabled = true
	RoomLighting.limit_sun(sun)
	assert_ne(sun.light_cull_mask & floor_mesh.layers, 0)
	room.free()
	sun.free()


func test_the_scripts_of_the_options_compile() -> void:
	for path: String in ["res://ui/settings_panel/settings_panel.gd", "res://ui/fps_counter/fps_counter.gd"]:
		assert_false((load(path) as GDScript).get_script_method_list().is_empty(), path)
