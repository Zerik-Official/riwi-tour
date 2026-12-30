## Sounds of the things the visitor uses: doors, roller blinds, the goods lift and the computers. Each one is heard from
## where it stands.
class_name InteractionSounds
extends Node

const _DOOR_OPEN: AudioStream = preload("res://world/audio/sounds/door_open.ogg")
const _DOOR_CLOSE: AudioStream = preload("res://world/audio/sounds/door_close.ogg")
const _BLIND: AudioStream = preload("res://world/audio/sounds/blind.ogg")
const _LIFT_MOTOR: AudioStream = preload("res://world/audio/sounds/elevator_motor.ogg")
const _LIFT_CHIME: AudioStream = preload("res://world/audio/sounds/elevator_chime.ogg")
const _COMPUTER: AudioStream = preload("res://world/audio/sounds/computer_open.ogg")
const _VOLUME_DB: float = -6.0
const _UNIT_SIZE: float = 4.0
const _REACH: float = 25.0


## Listens to the doors, the blinds and the lifts of [param model]; the sounds are freed with it.
func add_model(model: Node3D) -> void:
	for node: Node in model.find_children("*", "Node3D", true, false):
		if node is SwingDoor:
			(node as SwingDoor).moved.connect(_play_door.bind(_player_on(node)))
		elif node is RollerBlind:
			(node as RollerBlind).moved.connect(_play_blind.bind(_player_on(node)))
		elif node is Elevator:
			var player: AudioStreamPlayer3D = _player_on(node)
			(node as Elevator).departed.connect(_play.bind(player, _LIFT_MOTOR))
			(node as Elevator).arrived.connect(func(_is_below: bool) -> void: _play(player, _LIFT_CHIME))


## Sounds when [param computer] is opened.
func play_computer(computer: Node3D) -> void:
	var player: AudioStreamPlayer3D = computer.get_node_or_null(^"Sound") as AudioStreamPlayer3D
	_play(player if player != null else _player_on(computer), _COMPUTER)


func _play_door(is_open: bool, player: AudioStreamPlayer3D) -> void:
	_play(player, _DOOR_OPEN if is_open else _DOOR_CLOSE)


func _play_blind(_is_open: bool, player: AudioStreamPlayer3D) -> void:
	_play(player, _BLIND)


func _play(player: AudioStreamPlayer3D, stream: AudioStream) -> void:
	player.stream = stream
	player.play()


func _player_on(node: Node) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.name = "Sound"
	player.volume_db = _VOLUME_DB
	player.unit_size = _UNIT_SIZE
	player.max_distance = _REACH
	node.add_child(player)
	return player
