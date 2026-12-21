## Plain colour values that describe the sky and the light at one moment, for the tiers that avoid the Sky3D shader.
class_name SkyColors
extends RefCounted

## Colour of the sky straight above.
var top: Color
## Colour of the sky at the horizon.
var horizon: Color
## Colour of the ground seen below the horizon.
var ground: Color
## Single colour used when the sky is flat.
var flat: Color
## Colour of the ambient light.
var ambient: Color
## Colour of the direct light, sun or moon.
var light: Color


func _init(top_color: Color, horizon_color: Color, ground_color: Color, flat_color: Color, ambient_color: Color,
		light_color: Color) -> void:
	top = top_color
	horizon = horizon_color
	ground = ground_color
	flat = flat_color
	ambient = ambient_color
	light = light_color


## Returns the colours that lie [param weight] of the way from this set to [param other].
func mixed(other: SkyColors, weight: float) -> SkyColors:
	return SkyColors.new(top.lerp(other.top, weight), horizon.lerp(other.horizon, weight),
		ground.lerp(other.ground, weight), flat.lerp(other.flat, weight), ambient.lerp(other.ambient, weight),
		light.lerp(other.light, weight))


## Returns the colours under cloud: [param overcast] pulls them toward a flat grey of the same brightness,
## [param darkness] dims them and [param flash] lights them up with a cold white.
func weathered(overcast: float, darkness: float, flash: float) -> SkyColors:
	return SkyColors.new(_weather(top, overcast, darkness, flash), _weather(horizon, overcast, darkness, flash),
		_weather(ground, overcast, darkness, flash), _weather(flat, overcast, darkness, flash),
		_weather(ambient, overcast * 0.5, darkness * 0.5, flash), light)


static func _weather(color: Color, overcast: float, darkness: float, flash: float) -> Color:
	var grey: float = color.get_luminance() * 0.95
	var dimmed: Color = color.lerp(Color(grey, grey, grey), overcast) * (1.0 - darkness)
	return dimmed.lerp(Color(0.85, 0.9, 1.0), flash * 0.7)
