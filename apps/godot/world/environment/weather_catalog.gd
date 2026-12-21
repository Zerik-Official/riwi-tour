## Single source of truth for how every weather condition looks, in the order of [enum EnvironmentSnapshot.Condition].
class_name WeatherCatalog
extends RefCounted

const _ROWS: Array[Dictionary] = [
	{"cloud_cover": 0.0, "light_scale": 1.0, "ambient_scale": 1.0, "overcast": 0.0, "darkness": 0.0, "fog_density": 0.0, "rain": 0.0, "lightning": 0.0},
	{"cloud_cover": 0.35, "light_scale": 0.85, "ambient_scale": 1.0, "overcast": 0.2, "darkness": 0.0, "fog_density": 0.0, "rain": 0.0, "lightning": 0.0},
	{"cloud_cover": 0.75, "light_scale": 0.55, "ambient_scale": 0.9, "overcast": 0.65, "darkness": 0.12, "fog_density": 0.0, "rain": 0.0, "lightning": 0.0},
	{"cloud_cover": 0.8, "light_scale": 0.45, "ambient_scale": 0.85, "overcast": 0.85, "darkness": 0.12, "fog_density": 0.05, "rain": 0.0, "lightning": 0.0},
	{"cloud_cover": 0.85, "light_scale": 0.45, "ambient_scale": 0.8, "overcast": 0.7, "darkness": 0.18, "fog_density": 0.004, "rain": 0.3, "lightning": 0.0},
	{"cloud_cover": 0.95, "light_scale": 0.32, "ambient_scale": 0.7, "overcast": 0.82, "darkness": 0.28, "fog_density": 0.006, "rain": 0.65, "lightning": 0.0},
	{"cloud_cover": 1.0, "light_scale": 0.22, "ambient_scale": 0.58, "overcast": 0.9, "darkness": 0.4, "fog_density": 0.01, "rain": 1.0, "lightning": 0.0},
	{"cloud_cover": 1.0, "light_scale": 0.2, "ambient_scale": 0.5, "overcast": 0.92, "darkness": 0.52, "fog_density": 0.01, "rain": 1.0, "lightning": 1.0},
]

static var _profiles: Array[WeatherProfile] = []


## Returns the profile of [param condition].
static func profile_for(condition: EnvironmentSnapshot.Condition) -> WeatherProfile:
	if _profiles.is_empty():
		for row: Dictionary in _ROWS:
			var profile: WeatherProfile = WeatherProfile.new()
			for key: String in row:
				profile.set(key, row[key])
			_profiles.append(profile)
	return _profiles[condition]
