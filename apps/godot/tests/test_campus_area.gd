@tool
extends McpTestSuite


func suite_name() -> String:
	return "campus_area"


func test_the_rooms_are_roofed_and_the_street_is_not() -> void:
	assert_true(CampusArea.is_roofed(Vector3(-13.0, 1.6, 17.0)))
	assert_false(CampusArea.is_roofed(Vector3(0.0, 1.6, 26.0)))


func test_the_upper_floor_is_roofed_but_sees_the_streets() -> void:
	var upstairs: Vector3 = Vector3(-13.0, 7.25, 17.0)
	assert_true(CampusArea.is_roofed(upstairs))
	assert_false(CampusArea.is_enclosed(upstairs))
	assert_true(CampusArea.is_enclosed(Vector3(-13.0, 1.6, 17.0)))


func test_a_footprint_holds_the_points_under_its_roof() -> void:
	var room: Vector2 = Vector2(-13.0, 17.0)
	var holding: Array = Array(CampusArea.footprints()).filter(
		func(area: Vector4) -> bool:
			return room.x > area.x and room.y > area.y and room.x < area.z and room.y < area.w
	)
	assert_eq(holding.size(), 1)
