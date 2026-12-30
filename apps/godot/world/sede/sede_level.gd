## Furniture of the software factory of the campus, see [PropField], with the computers, the television and the zone of
## the room. The room itself comes with the ground floor of the campus, which loads and unloads with the distance; this
## scene is always there because the computers and the screens register when the game starts. [member spawn_position] is
## where a visitor is placed to enter it, just inside the door. Nothing is drawn beyond [constant _DRAW_DISTANCE] metres,
## so the furniture costs nothing from the street, see [DrawDistance]. The lamps of the campus light it, see
## [RoomLighting].
class_name SedeLevel
extends Node3D

const _DRAW_DISTANCE: float = 16.0
const _DRAW_MARGIN: float = 1.0

@onready var _spawn: Marker3D = $Spawn

## World position of the [code]Spawn[/code] marker, just inside the door of the room.
var spawn_position: Vector3:
	get:
		return _spawn.global_position


func _ready() -> void:
	DrawDistance.apply(self, _DRAW_DISTANCE, _DRAW_MARGIN)
	RoomLighting.receive(self)
