@tool
extends McpTestSuite

const _LiveScene: GDScript = preload("res://tests/live_scene.gd")
const _UPPER_FLOOR: String = "res://world/exterior/upper/upper_floor.tscn"

var _floor: Node3D = null


func suite_name() -> String:
	return "upper_floor"


func setup() -> void:
	_floor = _LiveScene.instantiate(_UPPER_FLOOR)
	(Engine.get_main_loop() as SceneTree).root.add_child(_floor)


func teardown() -> void:
	_floor.free()
	_floor = null


func test_every_classroom_has_its_own_screen() -> void:
	var ids: Array = _floor.find_children("Screen", "Node", true, false).map(
		func(screen: Node) -> String: return (screen as DisplayScreen).screen_id
	)
	ids.sort()
	assert_eq(ids, ["meeting-room-1/tv-01", "meeting-room-2/tv-01", "meeting-room-3/tv-01"])


func test_the_rooms_are_reported_but_not_required() -> void:
	var zones: Array[Node] = _floor.get_node("Rooms").get_children()
	assert_eq(zones.size(), 4)
	for zone: RoomZone in zones:
		assert_false(zone.room_id.is_empty())
		assert_false(zone.is_required)


func test_the_furniture_is_hidden_from_the_ground_floor() -> void:
	var visibility: FloorVisibility = _floor.get_node("FloorVisibility")
	var props: Node3D = _floor.get_node("Props")
	visibility.targets = [props]
	visibility.update_for(2.25)
	assert_false(props.visible)
	visibility.update_for(7.25)
	assert_true(props.visible)


func test_the_blinds_of_the_classrooms_hang_in_front_of_their_window() -> void:
	var blinds: Array[Node] = _floor.get_node("Blinds").get_children()
	assert_true(blinds.size() > 0)
	for blind: Node in blinds:
		var window: Node = _floor.get_node("Windows/" + String(blind.name).replace("Blind", "Window"))
		assert_eq(window.get("blind"), blind)


func test_the_strands_of_the_baskets_sway() -> void:
	var field: MultiMeshInstance3D = _floor.get_node("Props/Baskets").find_children("*", "MultiMeshInstance3D", true, false)[0]
	var swaying: int = 0
	for surface: int in field.multimesh.mesh.get_surface_count():
		swaying += int(field.multimesh.mesh.surface_get_material(surface) is ShaderMaterial)
	assert_true(swaying > 0)
