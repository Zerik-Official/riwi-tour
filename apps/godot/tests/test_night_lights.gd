## Checks that every street lamp lights the ground at night and that the light of the passage reaches the plaza.
@tool
extends McpTestSuite

const _LAMPS: int = 12

var _lights: NightLights
var _model: Node3D
var _camera: Camera3D
var _previous: Camera3D


func suite_name() -> String:
	return "night_lights"


func setup() -> void:
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	_previous = root.get_camera_3d()
	_lights = NightLights.new()
	_model = Node3D.new()
	_camera = Camera3D.new()
	for i: int in _LAMPS:
		var marker: Node3D = Node3D.new()
		marker.name = "StreetLamp%d" % i
		marker.position = Vector3(i * 30.0, 9.0, 0.0)
		_model.add_child(marker)
	for node: Node3D in [_model, _camera, _lights]:
		root.add_child(node)
	_camera.make_current()
	_lights.start(RenderQuality.new(BrowserStorage.new()))
	_lights.add_model(_model)


func teardown() -> void:
	for node: Node3D in [_lights, _model, _camera]:
		node.free()
	if is_instance_valid(_previous):
		_previous.make_current()


func test_no_lamp_is_out_while_the_visitor_walks() -> void:
	_lights.set_level(1.0)
	for step: int in 60:
		_camera.global_position = Vector3(step * 6.0, 1.7, 0.0)
		_lights._assign_lights()
		for marker: Node3D in _lights._markers:
			assert_true(_share_of(marker) > 0.99, "%s at step %d" % [marker.name, step])


func test_the_lamps_are_hidden_by_day() -> void:
	_lights.set_level(1.0)
	_lights.set_level(0.0)
	for marker: Node3D in _lights._markers:
		assert_false(marker.visible)


## Returns how much of its light a lamp gives between its pool and its real light, where 1 is all of it.
func _share_of(marker: Node3D) -> float:
	var share: float = _lights._pools[marker].albedo_color.r / NightLights._POOL_STRENGTH
	for light: SpotLight3D in _lights._lights:
		if light.visible and light.global_position.is_equal_approx(marker.global_position):
			share += light.light_energy / NightLights._LIGHT_ENERGY
	return share
