## The rain as it is heard from where the visitor stands.
##
## Outside it falls all around. Under the roof that sound goes away and the drops drum overhead, louder the deeper the
## visitor is in the building, while the rain of the street and of the plaza comes in from the side of every opening: the
## doors, which let more of it through when they are open, the windows and the arches of the passage. Close to the edge
## of a roof the water drips.
class_name RainSounds
extends Node3D

const _RAIN: AudioStream = preload("res://world/audio/sounds/rain.ogg")
const _NEAR: AudioStream = preload("res://world/audio/sounds/rain_near.ogg")
const _ROOF: AudioStream = preload("res://world/audio/sounds/rain_roof.ogg")
const _DRIP: AudioStream = preload("res://world/audio/sounds/rain_drip.ogg")
const _FADE_PER_SECOND: float = 0.9
const _OPEN_VOLUME: float = 0.6
const _OPEN_INDOORS: float = 0.05
const _ROOF_VOLUME: Vector2 = Vector2(0.18, 0.62)
const _ROOF_DEPTH: float = 7.0
const _OPENING_VOLUME: float = 0.9
const _DRIP_VOLUME: float = 0.55
const _CLOSED_DOOR: float = 0.3
const _DOOR_REACH: float = 2.5
const _UNIT_SIZE: float = 2.5
const _REACH: float = 16.0
## Every opening of the ground floor and how much rain it lets in, from 0 to 1.
const _OPENINGS: Dictionary[Vector3, float] = {
	Vector3(-5.8, 1.8, 26.1): _CLOSED_DOOR, Vector3(-20.2, 1.6, 20.2): _CLOSED_DOOR,
	Vector3(-6.0, 2.8, 19.2): 0.25, Vector3(-6.0, 2.8, 22.7): 0.25, Vector3(-12.8, 2.8, 11.3): 0.25,
	Vector3(-21.3, 2.2, 22.2): 1.0, Vector3(-24.6, 2.2, 22.2): 1.0, Vector3(-27.9, 2.2, 22.2): 1.0,
	Vector3(-31.2, 2.2, 22.2): 1.0, Vector3(-34.6, 2.2, 22.2): 1.0, Vector3(-47.8, 2.2, 22.2): 1.0,
	Vector3(-57.8, 2.2, 22.2): 1.0,
}
## Edges of the roofs where the water falls, over the street and over the plaza, each from its key to its value.
const _EAVES: Dictionary[Vector3, Vector3] = {
	Vector3(-5.6, 1.2, 11.5): Vector3(-5.6, 1.2, 40.7), Vector3(-19.8, 1.0, 22.0): Vector3(-62.8, 1.0, 22.0),
}

var _listener: Node3D
var _environment: EnvironmentSync
var _open: AudioStreamPlayer
var _roof: AudioStreamPlayer
var _drip: AudioStreamPlayer3D
var _openings: Dictionary[Vector3, AudioStreamPlayer3D] = {}
var _openness: Dictionary[Vector3, float] = {}
var _volumes: Dictionary[Node, float] = {}


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	var rain: float = _environment.rain_level
	var ear: Vector3 = _listener.global_position
	var is_inside: bool = CampusArea.is_roofed(ear)
	_fade(_open, open_volume(is_inside) * rain, delta)
	_fade(_roof, roof_volume(is_inside, distance_to_opening(ear)) * rain, delta)
	_drip.global_position = nearest_eave(ear)
	_fade(_drip, _DRIP_VOLUME * rain, delta)
	for opening: Vector3 in _openings:
		_fade(_openings[opening], _OPENING_VOLUME * _openness[opening] * rain if is_inside else 0.0, delta)


## Starts to follow [param listener] and the rain of [param environment].
func start(listener: Node3D, environment: EnvironmentSync) -> void:
	_listener = listener
	_environment = environment
	_open = _add_player(AudioStreamPlayer.new(), _RAIN)
	_roof = _add_player(AudioStreamPlayer.new(), _ROOF)
	_drip = _add_place(_DRIP, nearest_eave(listener.global_position))
	for opening: Vector3 in _OPENINGS:
		_openness[opening] = _OPENINGS[opening]
		_openings[opening] = _add_place(_NEAR, opening)
	set_process(true)


## Lets more rain in through the doors of [param model] while they are open.
func add_model(model: Node3D) -> void:
	for node: Node in model.find_children("*", "Node3D", true, false):
		if not node is SwingDoor:
			continue
		var opening: Vector3 = _nearest_opening((node as SwingDoor).global_position)
		if opening.distance_to((node as SwingDoor).global_position) < _DOOR_REACH:
			(node as SwingDoor).moved.connect(
				func(is_open: bool) -> void: _openness[opening] = 1.0 if is_open else _CLOSED_DOOR
			)


## Volume, from 0 to 1, of the rain that falls all around.
static func open_volume(is_inside: bool) -> float:
	return _OPEN_INDOORS if is_inside else _OPEN_VOLUME


## Volume, from 0 to 1, of the drops on the roof, [param depth] metres away from the nearest opening.
static func roof_volume(is_inside: bool, depth: float) -> float:
	return lerpf(_ROOF_VOLUME.x, _ROOF_VOLUME.y, clampf(depth / _ROOF_DEPTH, 0.0, 1.0)) if is_inside else 0.0


## Distance in metres from [param point] to the nearest opening of the ground floor.
static func distance_to_opening(point: Vector3) -> float:
	return _nearest_opening(point).distance_to(point)


## Point of the edge of the roofs nearest to [param point].
static func nearest_eave(point: Vector3) -> Vector3:
	var nearest: Vector3 = Vector3.INF
	for end: Vector3 in _EAVES:
		var candidate: Vector3 = Geometry3D.get_closest_point_to_segment(point, end, _EAVES[end])
		if candidate.distance_squared_to(point) < nearest.distance_squared_to(point):
			nearest = candidate
	return nearest


static func _nearest_opening(point: Vector3) -> Vector3:
	var nearest: Vector3 = Vector3.INF
	for opening: Vector3 in _OPENINGS:
		if opening.distance_squared_to(point) < nearest.distance_squared_to(point):
			nearest = opening
	return nearest


## Moves the volume of [param player] towards [param target]; a silent player stops so it costs nothing.
func _fade(player: Node, target: float, delta: float) -> void:
	var volume: float = move_toward(_volumes[player], target, _FADE_PER_SECOND * delta)
	if volume == _volumes[player]:
		return
	_volumes[player] = volume
	player.set(&"volume_linear", volume)
	var is_playing: bool = player.get(&"playing")
	if volume > 0.0 and not is_playing:
		player.call(&"play", randf_range(0.0, 5.0))
	elif volume == 0.0 and is_playing:
		player.call(&"stop")


func _add_place(stream: AudioStream, place: Vector3) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = _add_player(AudioStreamPlayer3D.new(), stream)
	player.unit_size = _UNIT_SIZE
	player.max_distance = _REACH
	player.global_position = place
	return player


func _add_player(player: Node, stream: AudioStream) -> Node:
	player.set(&"stream", stream)
	player.set(&"volume_linear", 0.0)
	add_child(player)
	_volumes[player] = 0.0
	return player
