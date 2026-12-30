## Footsteps of the visitor: one step for every stride walked on the floor, on concrete outside and on tile indoors.
class_name Footsteps
extends Node

const _STRIDE: float = 1.45
const _VOLUME_DB: float = -17.0
const _TELEPORT: float = 1.0
const _STREET: Array[AudioStream] = [
	preload("res://world/audio/sounds/step_street_1.ogg"), preload("res://world/audio/sounds/step_street_2.ogg"),
	preload("res://world/audio/sounds/step_street_3.ogg"), preload("res://world/audio/sounds/step_street_4.ogg"),
	preload("res://world/audio/sounds/step_street_5.ogg"), preload("res://world/audio/sounds/step_street_6.ogg"),
]
const _INDOOR: Array[AudioStream] = [
	preload("res://world/audio/sounds/step_indoor_1.ogg"), preload("res://world/audio/sounds/step_indoor_2.ogg"),
	preload("res://world/audio/sounds/step_indoor_3.ogg"), preload("res://world/audio/sounds/step_indoor_4.ogg"),
	preload("res://world/audio/sounds/step_indoor_5.ogg"), preload("res://world/audio/sounds/step_indoor_6.ogg"),
]

var _visitor: CharacterBody3D
var _player: AudioStreamPlayer
var _walked: float = 0.0
var _steps: int = 0
var _last_position: Vector3
var _last_index: int = -1

## Steps heard so far.
var step_count: int:
	get:
		return _steps


func _ready() -> void:
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	var moved: Vector3 = _visitor.global_position - _last_position
	_last_position = _visitor.global_position
	advance(Vector2(moved.x, moved.z).length(), _visitor.is_on_floor())


## Starts following [param visitor].
func start(visitor: CharacterBody3D) -> void:
	_visitor = visitor
	_last_position = visitor.global_position
	_player = AudioStreamPlayer.new()
	_player.volume_db = _VOLUME_DB
	add_child(_player)
	set_physics_process(true)


## Adds [param distance] metres walked and plays a step when they complete a stride. A jump in the position, as when the
## visitor is moved to another place, does not count.
func advance(distance: float, on_floor: bool) -> void:
	if not on_floor or distance > _TELEPORT:
		return
	_walked += distance
	if _walked < _STRIDE:
		return
	_walked = 0.0
	_steps += 1
	_play_step()


func _play_step() -> void:
	if _player == null:
		return
	var sounds: Array[AudioStream] = _INDOOR if CampusArea.is_roofed(_visitor.global_position) else _STREET
	_last_index = (_last_index + randi_range(1, sounds.size() - 1)) % sounds.size()
	_player.stream = sounds[_last_index]
	_player.pitch_scale = randf_range(0.92, 1.08)
	_player.play()
