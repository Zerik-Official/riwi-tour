## Turns the clock and the weather into the look of the sky and the light. Each render tier has its own applier, so
## the heavy Sky3D sky and the plain colour skies never share code paths.
class_name AtmosphereApplier
extends RefCounted


## Sets the calendar date of the sky, for the appliers that follow the real position of the sun.
func set_date(_date: Dictionary) -> void:
	pass


## Updates the sky and the light for [param hours] of the local day, the [param sunrise] and [param sunset] hours,
## the current [param weather] and the brightness of a lightning [param flash].
func apply(_hours: float, _sunrise: float, _sunset: float, _weather: WeatherProfile, _flash: float) -> void:
	pass
