@tool
extends McpTestSuite

const _DOOR: String = "res://world/exterior/models/doors/factory_door.glb"
const _ENTRANCE: String = "res://world/exterior/models/doors/entrance_door.glb"

var _root: Node3D = null
var _visitor: Visitor = null
var _prompt: InteractionPrompt = null
var _director: InteractionDirector = null


func suite_name() -> String:
	return "interaction"


func setup() -> void:
	_root = Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(_root)
	_visitor = Visitor.new()
	_visitor.settings = VisitorMovementSettings.new()
	var look: VisitorLook = VisitorLook.new()
	look.name = "VisitorLook"
	_visitor.add_child(look)
	var head: Node3D = Node3D.new()
	head.name = "Head"
	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera3D"
	head.add_child(camera)
	_visitor.add_child(head)
	_root.add_child(_visitor)
	_prompt = InteractionPrompt.new()
	_director = InteractionDirector.new()
	_director.visitor = _visitor
	_director.prompt = _prompt
	_root.add_child(_director)


func teardown() -> void:
	_root.free()
	_root = null
	_prompt.free()


func _make_door(model: String, position: Vector3) -> SwingDoor:
	var door: SwingDoor = SwingDoor.new()
	var mesh: Node3D = (load(model) as PackedScene).instantiate()
	mesh.name = "Model"
	door.add_child(mesh)
	door.position = position
	_root.add_child(door)
	return door


func _make_blind(position: Vector3) -> RollerBlind:
	var blind: RollerBlind = load("res://world/interaction/roller_blind.tscn").instantiate()
	blind.position = position
	_root.add_child(blind)
	return blind


func _make_elevator(starts_below: bool) -> Elevator:
	var elevator: Elevator = load("res://world/interaction/elevator.tscn").instantiate()
	elevator.starts_below = starts_below
	elevator.position = Vector3(0, 0, -1.5)
	_root.add_child(elevator)
	return elevator


func test_the_door_the_visitor_looks_at_from_close_is_offered() -> void:
	var door: SwingDoor = _make_door(_DOOR, Vector3(0, 0, -1.5))
	_director.scan()
	assert_eq(_director.target, door)
	assert_true(_prompt.visible)


func test_nothing_is_offered_far_away_behind_or_while_frozen() -> void:
	var door: SwingDoor = _make_door(_DOOR, Vector3(0, 0, -6))
	_director.scan()
	assert_eq(_director.target, null)
	door.position = Vector3(0, 0, 1.5)
	_director.scan()
	assert_eq(_director.target, null)
	door.position = Vector3(0, 0, -1.5)
	_visitor.controls_enabled = false
	_director.scan()
	assert_eq(_director.target, null)
	assert_false(_prompt.visible)


func test_acting_on_a_door_toggles_it() -> void:
	var door: SwingDoor = _make_door(_DOOR, Vector3(0, 0, -1.5))
	_director.scan()
	assert_eq(door.action_name(), &"door.open")
	_director.request_interaction()
	assert_true(door.is_open)
	assert_eq(door.action_name(), &"door.close")
	_director.request_interaction()
	assert_false(door.is_open)


func test_only_one_leaf_of_the_entrance_opens() -> void:
	var door: SwingDoor = _make_door(_ENTRANCE, Vector3.ZERO)
	door.starts_open = true
	var leaf: Node3D = door.get_node("Model/Leaf")
	var fixed: Array[Node] = door.get_node("Model").find_children("Fixed*", "MeshInstance3D")
	assert_true(is_equal_approx(absf(leaf.rotation.y), PI * 0.5))
	assert_eq(fixed.size(), 1)
	assert_eq((fixed[0] as Node3D).rotation.y, 0.0)


func test_a_blind_hangs_its_drop_and_rolls_up() -> void:
	var blind: RollerBlind = _make_blind(Vector3(0, 0, -1.5))
	blind.drop = 2.0
	assert_true(is_equal_approx(blind.hanging_length, 2.0))
	blind.starts_open = true
	assert_true(blind.hanging_length < 0.2)
	assert_eq(blind.action_name(), &"blind.close")


func test_a_blind_is_out_of_reach_from_the_other_side_of_the_wall() -> void:
	var blind: RollerBlind = _make_blind(Vector3(0, 0, -1.5))
	_director.scan()
	assert_eq(_director.target, blind)
	blind.rotation.y = PI
	_director.scan()
	assert_eq(_director.target, null)


func test_nothing_is_offered_through_a_wall() -> void:
	var door: SwingDoor = _make_door(_DOOR, Vector3(0, 0, -1.9))
	_director.scan()
	assert_eq(_director.target, door)
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(6, 6, 0.2)
	wall.add_child(shape)
	wall.position = Vector3(0, 0, -0.8)
	_root.add_child(wall)
	_director.scan()
	assert_eq(_director.target, null)


func test_of_two_things_in_view_the_one_nearer_to_its_centre_is_offered() -> void:
	var low: SwingDoor = _make_door(_DOOR, Vector3(0, 0, -1.5))
	var high: SwingDoor = _make_door(_DOOR, Vector3(0, 0, -1.5))
	high.focus_offset = Vector3(0, 1.5, 0)
	_director.scan()
	assert_eq(_director.target, low)
	_visitor.camera.rotation.x = deg_to_rad(40.0)
	_director.scan()
	assert_eq(_director.target, high)


func test_a_window_waits_behind_its_blind_and_closes_with_it() -> void:
	var blind: RollerBlind = _make_blind(Vector3(0, 1, -1.5))
	blind.starts_open = true
	var window: WindowCasement = WindowCasement.new()
	var leaves: Node3D = (load("res://world/exterior/models/doors/window_120.glb") as PackedScene).instantiate()
	leaves.name = "Model"
	window.add_child(leaves)
	window.blind = blind
	_root.add_child(window)
	assert_eq(window.action_name(), &"window.open")
	window.interact()
	assert_eq(window.action_name(), &"window.close")
	blind.starts_open = false
	assert_eq(window.action_name(), &"")
	window._on_blind_moved(false)
	assert_false(window.is_open)


func test_a_locked_door_offers_nothing() -> void:
	var door: SwingDoor = _make_door(_DOOR, Vector3(0, 0, -1.5))
	door.is_locked = true
	_director.scan()
	assert_eq(_director.target, null)


func test_the_elevator_door_opens_only_with_the_cabin_below() -> void:
	var elevator: Elevator = _make_elevator(false)
	var door: SwingDoor = elevator.get_node("Door")
	var cabin: Node3D = elevator.get_node("Model/Cabin")
	assert_eq(door.action_name(), &"")
	assert_true(is_equal_approx(cabin.position.y, elevator.travel))
	elevator.starts_below = true
	assert_eq(door.action_name(), &"door.open")
	assert_true(is_zero_approx(cabin.position.y))


func test_the_panel_says_where_the_cabin_would_go_and_rests_while_it_moves() -> void:
	var elevator: Elevator = _make_elevator(false)
	var panel: ElevatorPanel = elevator.get_node("Panel")
	assert_eq(panel.action_name(), &"elevator.call")
	panel.interact()
	assert_true(elevator.is_below)
	assert_eq(panel.action_name(), &"")
	assert_eq((elevator.get_node("Door") as SwingDoor).action_name(), &"")


func test_the_door_of_each_floor_opens_only_with_the_cabin_there() -> void:
	var elevator: Elevator = _make_elevator(false)
	var upper_door: SwingDoor = elevator.get_node("UpperFloor/Door")
	assert_eq(upper_door.action_name(), &"door.open")
	assert_true(is_equal_approx((elevator.get_node("Platform") as Node3D).position.y, elevator.travel))
	elevator.starts_below = true
	assert_eq(upper_door.action_name(), &"")
	assert_true(is_zero_approx((elevator.get_node("Platform") as Node3D).position.y))


func test_the_upper_panel_calls_the_cabin_or_sends_it_down() -> void:
	var elevator: Elevator = _make_elevator(true)
	var panel: ElevatorPanel = elevator.get_node("UpperFloor/Panel")
	assert_eq(panel.action_name(), &"elevator.call")
	elevator.starts_below = false
	assert_eq(panel.action_name(), &"elevator.send_down")


func test_the_panel_of_the_cabin_rests_while_it_is_empty() -> void:
	var elevator: Elevator = _make_elevator(true)
	assert_eq((elevator.get_node("Platform/Panel") as ElevatorPanel).action_name(), &"")
