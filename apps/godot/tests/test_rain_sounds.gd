@tool
extends McpTestSuite

const _STREET: Vector3 = Vector3(-2.0, 1.6, 26.0)
const _ENTRANCE: Vector3 = Vector3(-7.0, 1.6, 26.0)
const _ROOM: Vector3 = Vector3(-13.5, 1.6, 17.0)


func suite_name() -> String:
	return "rain_sounds"


func test_the_open_rain_almost_goes_away_under_the_roof() -> void:
	assert_true(RainSounds.open_volume(true) < RainSounds.open_volume(false) * 0.2)


func test_the_roof_is_silent_outside() -> void:
	assert_eq(RainSounds.roof_volume(false, 20.0), 0.0)


func test_the_roof_is_louder_deep_in_the_building() -> void:
	var by_the_door: float = RainSounds.roof_volume(true, RainSounds.distance_to_opening(_ENTRANCE))
	var in_the_room: float = RainSounds.roof_volume(true, RainSounds.distance_to_opening(_ROOM))
	assert_true(CampusArea.is_roofed(_ENTRANCE) and CampusArea.is_roofed(_ROOM))
	assert_true(in_the_room > by_the_door)


func test_the_water_drips_from_the_nearest_roof() -> void:
	assert_true(RainSounds.nearest_eave(_STREET).is_equal_approx(Vector3(-5.6, 1.2, 26.0)))
	assert_eq(RainSounds.nearest_eave(Vector3(-40.0, 1.6, 30.0)).z, 22.0)
