@tool
## Roller blind that the visitor rolls up and down.
##
## The node hangs from the cassette over the window, with the room towards its [code]+Z[/code]; the cloth, its weight bar
## and the bead chain are sized from [member width] and [member drop].
class_name RollerBlind
extends Interactable

const _ROLLED_LENGTH: float = 0.08

## Emitted when the visitor sets it moving.
signal moved(is_open: bool)
## Emitted when the cloth stops moving.
signal settled(is_open: bool)

## Width of the cloth.
@export_range(0.3, 5.0, 0.001, "suffix:m") var width: float = 1.1:
	set(value):
		width = value
		_refresh()
## Length of the cloth when it covers the window.
@export_range(0.3, 6.0, 0.001, "suffix:m") var drop: float = 2.7:
	set(value):
		drop = value
		_refresh()
## Whether the blind is rolled up when the scene loads.
@export var starts_open: bool = false:
	set(value):
		starts_open = value
		_is_open = value
		_opening = 1.0 if value else 0.0
		_refresh()
## Time the cloth takes to roll up or down.
@export_range(0.1, 5.0, 0.05, "suffix:s") var roll_seconds: float = 1.6

var _is_open: bool = false
var _opening: float = 0.0
var _tween: Tween = null

@onready var _cloth: MeshInstance3D = $Cloth
@onready var _bar: MeshInstance3D = $Bar
@onready var _chain: Node3D = $Chain

## Whether the blind is rolled up or on its way to it.
var is_open: bool:
	get:
		return _is_open

## Length of cloth hanging now.
var hanging_length: float:
	get:
		return lerpf(drop, _ROLLED_LENGTH, _opening)


func _ready() -> void:
	super()
	_refresh()


func action_name() -> StringName:
	return &"blind.close" if _is_open else &"blind.open"


func is_reachable_from(eye: Vector3) -> bool:
	return to_local(eye).z > 0.0


func interact() -> void:
	_is_open = not _is_open
	moved.emit(_is_open)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_roll, _opening, 1.0 if _is_open else 0.0, roll_seconds)
	_tween.finished.connect(func() -> void: settled.emit(_is_open))


func _roll(opening: float) -> void:
	_opening = opening
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	var length: float = hanging_length
	_cloth.scale = Vector3(width, length, 1.0)
	_cloth.position.y = -length * 0.5
	_bar.scale.x = width
	_bar.position.y = -length
	_chain.position.x = width * 0.5 - 0.02
