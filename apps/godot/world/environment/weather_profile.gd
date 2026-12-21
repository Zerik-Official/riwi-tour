## Numbers that describe how one weather condition looks. Every value is normalised, so two profiles can be mixed.
class_name WeatherProfile
extends Resource

## Extra cloud over the clear-day baseline, from 0 (baseline) to 1 (fully covered).
@export_range(0.0, 1.0, 0.01) var cloud_cover: float = 0.0
## Fraction of the direct light that reaches the ground.
@export_range(0.0, 1.0, 0.01) var light_scale: float = 1.0
## Fraction of the ambient light that is kept.
@export_range(0.0, 1.0, 0.01) var ambient_scale: float = 1.0
## How far the sky colours are pulled toward grey, for the tiers that paint the sky with plain colours.
@export_range(0.0, 1.0, 0.01) var overcast: float = 0.0
## How much the sky colours are dimmed.
@export_range(0.0, 1.0, 0.01) var darkness: float = 0.0
## Fog density added over the clear-day baseline, in the units of the Sky3D fog.
@export_range(0.0, 0.1, 0.0005) var fog_density: float = 0.0
## Share of the rain particles that are emitted.
@export_range(0.0, 1.0, 0.01) var rain: float = 0.0
## Whether lightning flashes now and then.
@export_range(0.0, 1.0, 0.01) var lightning: float = 0.0


## Returns the profile that lies [param weight] of the way from [param from] to [param to].
static func mixed(from: WeatherProfile, to: WeatherProfile, weight: float) -> WeatherProfile:
	var result: WeatherProfile = WeatherProfile.new()
	result.cloud_cover = lerpf(from.cloud_cover, to.cloud_cover, weight)
	result.light_scale = lerpf(from.light_scale, to.light_scale, weight)
	result.ambient_scale = lerpf(from.ambient_scale, to.ambient_scale, weight)
	result.overcast = lerpf(from.overcast, to.overcast, weight)
	result.darkness = lerpf(from.darkness, to.darkness, weight)
	result.fog_density = lerpf(from.fog_density, to.fog_density, weight)
	result.rain = lerpf(from.rain, to.rain, weight)
	result.lightning = lerpf(from.lightning, to.lightning, weight)
	return result
