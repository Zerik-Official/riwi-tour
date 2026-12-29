@tool
extends McpTestSuite


func suite_name() -> String:
	return "soundscape"


func _total(is_inside: bool, night: float) -> float:
	return Soundscape.mix(is_inside, night).values().reduce(func(sum: float, volume: float) -> float: return sum + volume, 0.0)


func test_only_one_street_sounds_at_each_end_of_the_day() -> void:
	for night: float in [0.0, 1.0]:
		var audible: Array = Soundscape.mix(false, night).values().filter(func(volume: float) -> bool: return volume > 0.0)
		assert_eq(audible.size(), 1)


func test_the_room_hums_only_inside() -> void:
	var outside: Dictionary = Soundscape.mix(false, 0.5)
	var inside: Dictionary = Soundscape.mix(true, 0.5)
	var louder: Array = inside.keys().filter(func(stream: AudioStream) -> bool: return inside[stream] > outside[stream])
	assert_eq(louder.size(), 1)
	assert_true(_total(false, 0.0) > 0.0)
