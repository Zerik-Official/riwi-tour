## Light that leaves the covered passage of the campus at night and falls on the tiles of the Fábrica. The lamps of the
## passage are baked and only light the rooms, so without this the plaza is dark right at its columns. The lights have
## no shadows and stop drawing far from the camera.
class_name NightSpill
extends Node3D

const _ENERGY: float = 4.0

@export var color: Color = Color(1.0, 0.97, 0.9)

var _lights: Array[SpotLight3D] = []


func _ready() -> void:
	add_to_group(NightLights.GROUP)
	for marker: Node in get_children():
		if marker is SpotLight3D:
			_lights.append(marker)
			(marker as SpotLight3D).light_color = color
	set_night_level(0.0)


## Lights the plaza by [param level], from 0 by day to 1 at night.
func set_night_level(level: float) -> void:
	for light: SpotLight3D in _lights:
		light.visible = level > 0.0
		light.light_energy = _ENERGY * level
