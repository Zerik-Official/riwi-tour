## Ceiling fan whose blades turn all the time.
##
## The blades are the mesh of the model called [code]Blades[/code].
class_name CeilingFan
extends Node3D

const _BLADES: NodePath = ^"Blades"

## Turns per second of the blades.
@export var turns_per_second: float = 1.6

var _blades: Node3D = null


func _ready() -> void:
	_blades = get_node_or_null(_BLADES) as Node3D
	set_process(_blades != null)


func _process(delta: float) -> void:
	_blades.rotate_y(-TAU * turns_per_second * delta)
