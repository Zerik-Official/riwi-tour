@tool
extends McpTestSuite

var _zone: RoomZone = null
var _entered: Array[String] = []
var _exited: Array[String] = []


func suite_name() -> String:
	return "room_zone"


func setup() -> void:
	_entered.clear()
	_exited.clear()
	_zone = RoomZone.new()
	_zone.room_id = "sala-1"
	_zone.visitor_entered.connect(func(zone: RoomZone) -> void: _entered.append(zone.room_id))
	_zone.visitor_exited.connect(func(zone: RoomZone) -> void: _exited.append(zone.room_id))


func teardown() -> void:
	_zone.free()


func test_the_visitor_entering_and_leaving_is_reported() -> void:
	var visitor: Visitor = Visitor.new()
	_zone._on_body_entered(visitor)
	_zone._on_body_exited(visitor)
	visitor.free()
	assert_eq(_entered, ["sala-1"])
	assert_eq(_exited, ["sala-1"])


func test_other_bodies_are_ignored() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	_zone._on_body_entered(body)
	_zone._on_body_exited(body)
	body.free()
	assert_eq(_entered.size(), 0)
	assert_eq(_exited.size(), 0)


func test_a_zone_without_an_id_is_a_configuration_warning() -> void:
	assert_eq(_zone._get_configuration_warnings().size(), 0)
	_zone.room_id = ""
	assert_eq(_zone._get_configuration_warnings().size(), 1)
