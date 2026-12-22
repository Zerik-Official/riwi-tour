## Room of the venue with its props, see [PropField]. [member spawn_position] is where a visitor is placed to enter it.
## The room stands far from the streets, so its meshes are not drawn beyond [constant _DRAW_DISTANCE] metres and cost
## nothing while the visitor walks outside, see [DrawDistance].
class_name SedeLevel
extends Node3D

const _DRAW_DISTANCE: float = 100.0
const _DRAW_MARGIN: float = 10.0

@onready var _spawn: Marker3D = $Spawn

## World position of the [code]Spawn[/code] marker, in the middle of the hall.
var spawn_position: Vector3:
	get:
		return _spawn.global_position


func _ready() -> void:
	DrawDistance.apply(self, _DRAW_DISTANCE, _DRAW_MARGIN)
