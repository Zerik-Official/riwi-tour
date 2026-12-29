## Background sound of the experience: the street by day and by night, the hum of the rooms and the thunder. The rain
## has its own sounds, see [RainSounds].
##
## The loops always run and only their volume moves, so passing the door or the evening fades one into the other. Indoors
## the street is heard from far away. Now and then a car passes while the visitor is outside.
class_name Soundscape
extends Node

const _STREET_DAY: AudioStream = preload("res://world/audio/sounds/street_day.ogg")
const _STREET_NIGHT: AudioStream = preload("res://world/audio/sounds/street_night.ogg")
const _ROOM: AudioStream = preload("res://world/audio/sounds/office_room.ogg")
const _THUNDER: AudioStream = preload("res://world/audio/sounds/thunder.ogg")
const _CAR: AudioStream = preload("res://world/audio/sounds/car_pass.ogg")
const _FADE_PER_SECOND: float = 0.9
const _STREET_VOLUME: float = 0.32
const _ROOM_VOLUME: float = 0.3
const _MUFFLED: float = 0.16
const _THUNDER_DB: float = -5.0
const _THUNDER_DELAY: Vector2 = Vector2(0.4, 2.2)
const _CAR_DB: float = -14.0
const _CAR_GAP: Vector2 = Vector2(18.0, 45.0)

var _loops: Dictionary[AudioStream, AudioStreamPlayer] = {}
var _volumes: Dictionary[AudioStream, float] = {}
var _thunder: AudioStreamPlayer
var _car: AudioStreamPlayer
var _listener: Node3D
var _environment: EnvironmentSync
var _until_car: float = _CAR_GAP.x


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	var is_inside: bool = CampusArea.is_roofed(_listener.global_position)
	var targets: Dictionary[AudioStream, float] = mix(is_inside, _environment.night_level)
	for stream: AudioStream in targets:
		_volumes[stream] = move_toward(_volumes[stream], targets[stream], _FADE_PER_SECOND * delta)
		_loops[stream].volume_linear = _volumes[stream]
	_until_car -= delta
	if _until_car <= 0.0:
		_until_car = randf_range(_CAR_GAP.x, _CAR_GAP.y)
		if not is_inside:
			_car.pitch_scale = randf_range(0.9, 1.1)
			_car.play()


## Starts the sound around [param listener], following the hour and the weather of [param environment].
func start(listener: Node3D, environment: EnvironmentSync) -> void:
	_listener = listener
	_environment = environment
	for stream: AudioStream in [_STREET_DAY, _STREET_NIGHT, _ROOM]:
		_loops[stream] = _create_player(stream, -80.0)
		_volumes[stream] = 0.0
		_loops[stream].play()
	_thunder = _create_player(_THUNDER, _THUNDER_DB)
	_car = _create_player(_CAR, _CAR_DB)
	environment.lightning_struck.connect(_on_lightning_struck)
	set_process(true)


## Returns the volume of every loop, from 0 to 1, for the place and the [param night] level.
static func mix(is_inside: bool, night: float) -> Dictionary[AudioStream, float]:
	var openness: float = _MUFFLED if is_inside else 1.0
	return {
		_STREET_DAY: _STREET_VOLUME * (1.0 - night) * openness,
		_STREET_NIGHT: _STREET_VOLUME * night * openness,
		_ROOM: _ROOM_VOLUME if is_inside else 0.0,
	}


func _on_lightning_struck() -> void:
	await get_tree().create_timer(randf_range(_THUNDER_DELAY.x, _THUNDER_DELAY.y)).timeout
	_thunder.pitch_scale = randf_range(0.85, 1.1)
	_thunder.play()


func _create_player(stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	return player
