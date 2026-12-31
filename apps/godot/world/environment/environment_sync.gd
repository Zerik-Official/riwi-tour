## Keeps the sky, the light and the rain of the campus in step with the real moment in Barranquilla.
##
## It starts at once with a clear day at the device time converted to the Barranquilla time zone, asks the backend
## for the real state in the background and never waits for it. From then on the clock runs in real time, every answer
## corrects its drift and a new weather fades in over several seconds. If the backend fails the last known state and
## the own clock keep going. Time and weather are visual only: nothing here touches the visitor or the saved progress.
##
## A forced state, see [EnvironmentOverride], replaces all of this with a frozen phase and condition until
## [method resume_live].
class_name EnvironmentSync
extends Node

## Emitted when the artificial lights should change, from 0 by day to 1 at night or in the dark of a storm.
signal night_level_changed(level: float)
## Emitted when a lightning flash starts.
signal lightning_struck

## Seconds between two updates of the sky while nothing is fading.
const IDLE_APPLY_SECONDS: float = 0.25
## Seconds between two updates of the sky while the weather fades or lightning flashes.
const ACTIVE_APPLY_SECONDS: float = 1.0 / 30.0

const _LIGHTS_ON_DAYLIGHT: Vector2 = Vector2(0.12, 0.5)
const _LIGHTS_ON_DARKNESS: Vector2 = Vector2(0.45, 0.8)

var _snapshot: EnvironmentSnapshot
var _clock: DayClock
var _blend: WeatherBlend
var _flash: LightningFlash = LightningFlash.new()
var _applier: AtmosphereApplier
var _rain: RainEffect
var _client: EnvironmentClient
var _forced: bool = false
var _since_apply: float = 0.0
var _flash_level: float = 0.0
var _night_level: float = 0.0

## Hours since midnight in Barranquilla, as the clock shows them now.
var local_hours: float:
	get:
		return _clock.hours

## How much the artificial lights are needed now, from 0 by day to 1 at night.
var night_level: float:
	get:
		return _night_level

## How heavy the rain is now, from 0 to 1.
var rain_level: float:
	get:
		return _blend.current.rain if _blend != null else 0.0

## Phase of the day at the current hour.
var phase: EnvironmentSnapshot.Phase:
	get:
		return SkyPalette.phase_at(_clock.hours, _snapshot.sunrise_hours, _snapshot.sunset_hours)

## Phase named by the last state received, which can differ from [member phase] around the changes of phase.
var reported_phase: EnvironmentSnapshot.Phase:
	get:
		return _snapshot.reported_phase

## Condition of the weather that is shown, or is fading in.
var condition: EnvironmentSnapshot.Condition:
	get:
		return _snapshot.condition

## Whether the state is forced and therefore never refreshed from the backend.
var is_forced: bool:
	get:
		return _forced

## Result of the last request to the backend.
var refresh_status: EnvironmentClient.Status:
	get:
		return _client.status

## Unix time of the last usable answer of the backend, or zero when there was none.
var last_refresh_at: float:
	get:
		return _client.last_success_at


func _process(delta: float) -> void:
	if _applier == null:
		return
	_clock.step(delta)
	_blend.step(delta)
	var previous_flash: float = _flash_level
	_flash_level = _flash.step(delta, _blend.current.lightning)
	if previous_flash <= 0.0 and _flash_level > 0.0:
		lightning_struck.emit()
	_rain.set_intensity(_blend.current.rain)
	_since_apply += delta
	var busy: bool = _blend.is_fading or _flash_level > 0.0
	if _since_apply >= (ACTIVE_APPLY_SECONDS if busy else IDLE_APPLY_SECONDS):
		_apply()


## Starts the synchronisation for the sky that [param world_environment] holds. The sky is the Sky3D node on the high
## tier and the background with a [LightSky] that [RenderQuality] built on the others. [param sun] is the light that
## follows the sun and [param rain] receives the particle budget of the tier.
func start(quality: RenderQuality, world_environment: WorldEnvironment, sun: DirectionalLight3D, flare: SunFlare,
		rain: RainEffect) -> void:
	_rain = rain
	_rain.configure(quality.rain_particles(), quality.tier == RenderQuality.Tier.LOW)
	_applier = _create_applier(quality, world_environment, sun, flare)
	_snapshot = EnvironmentSnapshot.from_device_clock(Time.get_unix_time_from_system())
	_clock = DayClock.new(_snapshot.hours)
	_blend = WeatherBlend.new(WeatherCatalog.profile_for(_snapshot.condition))
	_client = EnvironmentClient.new()
	_client.name = "EnvironmentClient"
	_client.response_received.connect(_on_response_received)
	add_child(_client)
	var requested: String = EnvironmentOverride.requested()
	if requested.is_empty() or not force(requested):
		_applier.set_date(_snapshot.date)
		_apply()
		_client.start(EnvironmentConfig.resolve_backend_url())


## Shows a forced state such as [code]night,rain[/code] at once, with a frozen clock, and stops asking the backend.
## Returns [code]false[/code] and changes nothing when no word of [param request] is a phase or a condition.
func force(request: String) -> bool:
	var forced: EnvironmentSnapshot = EnvironmentSnapshot.from_forced(request, _snapshot)
	if forced == null:
		return false
	_forced = true
	_snapshot = forced
	_clock = DayClock.new(forced.hours, true)
	_blend = WeatherBlend.new(WeatherCatalog.profile_for(forced.condition))
	_client.stop()
	_applier.set_date(forced.date)
	_apply()
	print("[Environment] forced state: %s" % request)
	return true


## Drops a forced state and goes back to the real time and weather, as if it had just started.
func resume_live() -> void:
	_forced = false
	_snapshot = EnvironmentSnapshot.from_device_clock(Time.get_unix_time_from_system())
	_clock = DayClock.new(_snapshot.hours)
	_blend.fade_to(WeatherCatalog.profile_for(_snapshot.condition))
	_applier.set_date(_snapshot.date)
	_apply()
	_client.start(EnvironmentConfig.resolve_backend_url())


func _create_applier(quality: RenderQuality, world_environment: WorldEnvironment, sun: DirectionalLight3D,
		flare: SunFlare) -> AtmosphereApplier:
	if quality.tier == RenderQuality.Tier.HIGH:
		return Sky3DAtmosphere.new(world_environment as Sky3D, flare)
	return SimpleSkyAtmosphere.new(world_environment.environment, sun, world_environment.get_child(0) as LightSky)


func _apply() -> void:
	_since_apply = 0.0
	_applier.apply(_clock.hours, _snapshot.sunrise_hours, _snapshot.sunset_hours, _blend.current, _flash_level)
	_update_night_level()


func _update_night_level() -> void:
	var daylight: float = SkyPalette.daylight_at(_clock.hours, _snapshot.sunrise_hours, _snapshot.sunset_hours)
	var dark: float = 1.0 - smoothstep(_LIGHTS_ON_DAYLIGHT.x, _LIGHTS_ON_DAYLIGHT.y, daylight)
	var stormy: float = smoothstep(_LIGHTS_ON_DARKNESS.x, _LIGHTS_ON_DARKNESS.y, _blend.current.darkness)
	var level: float = maxf(dark, stormy)
	if not is_equal_approx(level, _night_level):
		_night_level = level
		night_level_changed.emit(level)


func _on_response_received(response: Dictionary) -> void:
	var received: EnvironmentSnapshot = EnvironmentSnapshot.from_response(response, _snapshot, Time.get_unix_time_from_system())
	if received == null:
		push_warning("[Environment] the response has no usable local_time, keeping the last known state")
		return
	_snapshot = received
	_clock.correct_to(received.hours)
	_blend.fade_to(WeatherCatalog.profile_for(received.condition))
	_applier.set_date(received.date)
