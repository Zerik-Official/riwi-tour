@tool
extends McpTestSuite

const _LiveScene: GDScript = preload("res://tests/live_scene.gd")

var _visitor: Visitor = null
var _overlay: DebugOverlay = null


func suite_name() -> String:
	return "visitor_flight"


func setup() -> void:
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	_visitor = _LiveScene.instantiate("res://actors/visitor/visitor.tscn")
	_visitor.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(_visitor)
	_overlay = _LiveScene.instantiate("res://ui/debug_overlay/debug_overlay.tscn")
	root.add_child(_overlay)
	_overlay.bind(_visitor, null, null)


func teardown() -> void:
	_overlay.free()
	_visitor.free()


func _press(keycode: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	_overlay._unhandled_input(event)


func test_a_flight_goes_through_walls_and_its_end_brings_them_back() -> void:
	var mask: int = _visitor.collision_mask
	_visitor.is_flying = true
	assert_eq(_visitor.collision_mask, 0)
	_visitor.is_flying = true
	_visitor.is_flying = false
	assert_eq(_visitor.collision_mask, mask)
	assert_eq(_visitor.motion_mode, CharacterBody3D.MOTION_MODE_GROUNDED)


func test_v_starts_the_flight_only_with_the_menu_open_and_always_ends_it() -> void:
	_press(KEY_V)
	assert_false(_visitor.is_flying)
	_overlay.visible = true
	_press(KEY_V)
	assert_true(_visitor.is_flying)
	_overlay.visible = false
	_press(KEY_V)
	assert_false(_visitor.is_flying)


func test_the_slider_sets_the_speed() -> void:
	var slider: HSlider = _overlay.get_node("Root/Panel/Layout/Scroll/Content/Flight/Content/Speed/Slider")
	slider.value = 30.0
	assert_eq(_visitor.fly_speed, 30.0)


func test_there_is_a_button_with_icon_for_every_weather_and_phase() -> void:
	var sky: Node = _overlay.get_node("Root/Panel/Layout/Scroll/Content/Sky")
	var weather: Array[Node] = sky.get_node("Weather/Content/Grid").get_children()
	assert_eq(weather.size(), EnvironmentSnapshot.Condition.size())
	assert_eq(sky.get_node("Time/Content/Grid").get_child_count(), EnvironmentSnapshot.Phase.size())
	for button: Node in weather:
		assert_true((button as Button).icon != null)
