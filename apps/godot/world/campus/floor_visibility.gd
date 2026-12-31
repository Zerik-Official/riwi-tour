## Draws the furniture of a floor of the campus only while the camera is at a height from which it can be seen.
##
## The ceiling between both floors hides one from the other, but the engine would still draw everything behind it.
class_name FloorVisibility
extends Node

## What is shown and hidden together.
@export var targets: Array[Node3D] = []
## Lowest height of the camera, in the world, from which the targets are drawn.
@export_range(-100.0, 100.0, 0.05, "suffix:m") var from_height: float = -100.0
## Highest one.
@export_range(-100.0, 1000.0, 0.05, "suffix:m") var to_height: float = 1000.0

var _is_shown: bool = true


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		update_for(camera.global_position.y)


## Shows or hides the targets for a camera at [param height].
func update_for(height: float) -> void:
	var is_shown: bool = height >= from_height and height <= to_height
	if is_shown == _is_shown:
		return
	_is_shown = is_shown
	for target: Node3D in targets:
		target.visible = is_shown
