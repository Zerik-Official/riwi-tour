@tool
extends McpTestSuite

var _root: Node = null
var _visitor: Visitor = null
var _touch: TouchControls = null
var _prompt: InteractionPrompt = null
var _menu: ComputerMenu = null
var _focus: ComputerFocus = null
var _opened: Array[String] = []
var _closed: Array[int] = []


func suite_name() -> String:
	return "computer_focus"


func setup() -> void:
	_opened.clear()
	_closed.clear()
	_root = Node.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(_root)
	_visitor = _make_visitor()
	_root.add_child(_visitor)
	_touch = TouchControls.new()
	_prompt = InteractionPrompt.new()
	_menu = ComputerMenu.new()
	_focus = ComputerFocus.new()
	_focus.visitor = _visitor
	_focus.touch_controls = _touch
	_focus.prompt = _prompt
	_focus.menu = _menu
	_root.add_child(_focus)
	_focus.computer_opened.connect(func(computer: Computer) -> void: _opened.append(computer.device_id))
	_focus.computer_closed.connect(func(_computer: Computer, seconds: int) -> void: _closed.append(seconds))


func teardown() -> void:
	_root.free()
	_root = null
	for node: Node in [_touch, _prompt, _menu]:
		node.free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _make_visitor() -> Visitor:
	var visitor: Visitor = Visitor.new()
	visitor.settings = VisitorMovementSettings.new()
	visitor.add_child(VisitorLook.new())
	visitor.get_child(0).name = "VisitorLook"
	var head: Node3D = Node3D.new()
	head.name = "Head"
	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera3D"
	head.add_child(camera)
	visitor.add_child(head)
	return visitor


func _make_computer(device_id: String, is_on: bool = true) -> Computer:
	var computer: Computer = load("res://world/computer/computer.tscn").instantiate()
	computer.device_id = device_id
	computer.is_on = is_on
	_root.add_child(computer)
	return computer


func test_the_prompt_is_offered_only_near_a_computer_that_is_on() -> void:
	var computer: Computer = _make_computer("sala-1/pc-01")
	_focus.start()
	assert_false(_prompt.visible)
	computer._on_body_entered(_visitor)
	assert_true(_prompt.visible)
	assert_eq(_focus.available_computer, computer)
	computer.is_on = false
	assert_false(_prompt.visible)
	assert_eq(_focus.available_computer, null)
	computer.is_on = true
	computer._on_body_exited(_visitor)
	assert_false(_prompt.visible)


func test_other_bodies_do_not_make_the_computer_available() -> void:
	var computer: Computer = _make_computer("sala-1/pc-01")
	_focus.start()
	computer._on_body_entered(StaticBody3D.new())
	assert_false(computer.is_available)


func test_using_a_computer_freezes_the_visitor_and_hides_the_touch_controls() -> void:
	var computer: Computer = _make_computer("sala-1/pc-02")
	_focus.start()
	computer._on_body_entered(_visitor)
	_focus.request_use()
	assert_eq(_focus.state_name, EnteringState.STATE_NAME)
	assert_false(_visitor.controls_enabled)
	assert_false(_touch.visible)
	assert_false(_prompt.visible)
	assert_eq(_focus.current_computer, computer)
	assert_eq(_opened, ["sala-1/pc-02"])
	assert_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE)


func test_leaving_gives_the_controls_back() -> void:
	var computer: Computer = _make_computer("sala-1/pc-02")
	_focus.start()
	computer._on_body_entered(_visitor)
	_focus.request_use()
	_focus.end_use()
	assert_true(_visitor.controls_enabled)
	assert_eq(_focus.current_computer, null)
	assert_eq(_closed.size(), 1)
	assert_true(_visitor.camera.current)


func test_a_computer_that_is_off_cannot_be_used() -> void:
	var computer: Computer = _make_computer("sala-1/pc-03", false)
	_focus.start()
	computer._on_body_entered(_visitor)
	_focus.request_use()
	assert_eq(_focus.state_name, RoamingState.STATE_NAME)
	assert_true(_visitor.controls_enabled)


func test_duplicated_ids_are_reported_as_a_configuration_warning() -> void:
	var first: Computer = _make_computer("sala-1/pc-04")
	var second: Computer = _make_computer("sala-1/pc-04")
	assert_eq(first._get_configuration_warnings().size(), 1)
	assert_eq(second._get_configuration_warnings().size(), 1)
	second.device_id = "sala-1/pc-05"
	assert_eq(first._get_configuration_warnings().size(), 0)


func test_an_empty_id_is_reported_as_a_configuration_warning() -> void:
	assert_eq(_make_computer("")._get_configuration_warnings().size(), 1)
