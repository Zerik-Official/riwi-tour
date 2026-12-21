@tool
extends McpTestSuite

var _overlay: DebugOverlay = null
var _requests: Array[StringName] = []
var _added_toggle_action: bool = false


func suite_name() -> String:
	return "debug_teleports"


func setup() -> void:
	_requests.clear()
	_added_toggle_action = not InputMap.has_action(&"toggle_debug")
	if _added_toggle_action:
		InputMap.add_action(&"toggle_debug")
	_overlay = DebugOverlay.new()
	var parent: Node = _overlay
	for node_name: String in ["Panel", "Margin", "Content"]:
		var child: Node = Control.new()
		child.name = node_name
		parent.add_child(child)
		parent = child
	var label: Label = Label.new()
	label.name = "Label"
	parent.add_child(label)
	var teleports: HBoxContainer = HBoxContainer.new()
	teleports.name = "Teleports"
	parent.add_child(teleports)
	(Engine.get_main_loop() as SceneTree).root.add_child(_overlay)
	_overlay.teleport_requested.connect(func(destination: StringName) -> void: _requests.append(destination))
	_overlay.set_teleports({&"street": "Calle", &"sede": "Sede"})


func teardown() -> void:
	_overlay.free()
	_overlay = null
	if _added_toggle_action:
		InputMap.erase_action(&"toggle_debug")


func _buttons() -> Array[Node]:
	return _overlay.get_node("Panel/Margin/Content/Teleports").get_children()


func test_one_button_per_destination_numbered_from_f2() -> void:
	var buttons: Array[Node] = _buttons()
	assert_eq(buttons.size(), 2)
	assert_eq((buttons[0] as Button).text, "F2 · Calle")
	assert_eq((buttons[1] as Button).text, "F3 · Sede")


func test_pressing_a_button_requests_its_destination() -> void:
	(_buttons()[1] as Button).pressed.emit()
	assert_eq(_requests, [&"sede"])


func test_buttons_do_not_take_the_keyboard_focus() -> void:
	for button: Node in _buttons():
		assert_eq((button as Button).focus_mode, Control.FOCUS_NONE)


func test_setting_the_teleports_again_replaces_the_buttons() -> void:
	_overlay.set_teleports({&"sede": "Sede"})
	assert_eq(_buttons().size(), 1)


func _key(keycode: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	return event


func test_f_keys_request_the_destinations_only_while_the_overlay_is_open() -> void:
	_overlay._unhandled_input(_key(KEY_F3))
	assert_eq(_requests.size(), 0)
	_overlay.visible = true
	_overlay._unhandled_input(_key(KEY_F3))
	_overlay._unhandled_input(_key(KEY_F2))
	_overlay._unhandled_input(_key(KEY_F4))
	assert_eq(_requests, [&"sede", &"street"])
