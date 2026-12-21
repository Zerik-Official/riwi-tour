## Room of the venue with its props, see [PropField]. [member spawn_position] is where a visitor is placed to enter it.
class_name SedeLevel
extends Node3D

@onready var _spawn: Marker3D = $Spawn

## World position of the [code]Spawn[/code] marker, in the middle of the hall.
var spawn_position: Vector3:
	get:
		return _spawn.global_position
