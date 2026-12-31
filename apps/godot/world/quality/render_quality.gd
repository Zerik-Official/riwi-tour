## Chooses how much work the renderer is given and applies it to the world.
##
## The Sky3D shader reads the time and the sun direction, so its radiance map is redrawn every frame, and some mobile
## GPUs lose the WebGL context or crash while they draw it. The medium and low tiers therefore replace Sky3D with a
## [LightSky]. [EnvironmentSync] keeps that sky in step with the day and the weather through plain
## colour values, and the rain is scaled down per tier, see [method rain_particles].
##
## The tier comes, in order, from the [code]quality[/code] query parameter of the page URL, from
## [constant QUALITY_KEY] in the browser storage, which the visitor sets on the page and the page sets to
## [code]low[/code] after a WebGL context loss, and finally from the device: phones and touch devices on the web start in
## [constant Tier.MEDIUM] and everything else in [constant Tier.HIGH].
##
## The lighter tiers also shrink the textures downloaded at run time, draw
## the street furniture over a shorter distance and leave the windows without local reflections, see
## [method texture_max_size], [method props_draw_distance] and [method local_reflections].
class_name RenderQuality
extends RefCounted

## Rendering profiles, from the richest to the lightest.
enum Tier { HIGH, MEDIUM, LOW }

## Storage key holding the chosen tier as [code]high[/code], [code]medium[/code] or [code]low[/code].
const QUALITY_KEY: String = "riwi_graphics_quality"

const _TIER_NAMES: Dictionary[String, Tier] = {"high": Tier.HIGH, "medium": Tier.MEDIUM, "low": Tier.LOW}
const _QUALITY_QUERY: String = "new URLSearchParams(window.location.search).get('quality') || ''"
const _RAIN_PARTICLES: Dictionary[Tier, int] = {Tier.HIGH: 2400, Tier.MEDIUM: 700, Tier.LOW: 220}
const _PROPS_DRAW_DISTANCE: Dictionary[Tier, float] = {Tier.HIGH: 170.0, Tier.MEDIUM: 120.0, Tier.LOW: 85.0}
const _LEAVES_DRAW_DISTANCE: Dictionary[Tier, float] = {Tier.HIGH: 45.0, Tier.MEDIUM: 28.0, Tier.LOW: 12.0}
const _STREET_LIGHTS: Dictionary[Tier, int] = {Tier.HIGH: 5, Tier.MEDIUM: 2, Tier.LOW: 0}
const _MSAA: Dictionary[Tier, Viewport.MSAA] = {
	Tier.HIGH: Viewport.MSAA_4X, Tier.MEDIUM: Viewport.MSAA_2X, Tier.LOW: Viewport.MSAA_DISABLED,
}
const _STREET_SHADOW_DISTANCE: Dictionary[Tier, float] = {Tier.HIGH: 90.0, Tier.MEDIUM: 45.0, Tier.LOW: 30.0}
## Error, in pixels, allowed when a mesh far away is drawn with fewer triangles.
const _MESH_ERROR: Dictionary[Tier, float] = {Tier.HIGH: 1.0, Tier.MEDIUM: 2.0, Tier.LOW: 3.0}
const _TONEMAP_EXPOSURE: float = 0.72
const _TONEMAP_WHITE: float = 3.0
const _HIGH_TEXTURE_SIZE: int = 1024
const _MEDIUM_TEXTURE_SIZE: int = 512
const _LOW_TEXTURE_SIZE: int = 256

## Profile chosen for this device.
var tier: Tier


func _init(storage: BrowserStorage) -> void:
	tier = _detect(storage)


## Returns the storage name of [member tier], as accepted by [constant QUALITY_KEY].
func tier_name() -> String:
	return name_of(tier)


## Returns the storage name of [param which], as accepted by [constant QUALITY_KEY].
static func name_of(which: Tier) -> String:
	return _TIER_NAMES.find_key(which)


## Returns how many rain particles the chosen [member tier] may draw at the heaviest rain.
func rain_particles() -> int:
	return _RAIN_PARTICLES[tier]


## Returns the distance, in metres, from the camera to the centre of a chunk of street furniture beyond which the
## chunk is not drawn in the chosen [member tier].
func props_draw_distance() -> float:
	return _PROPS_DRAW_DISTANCE[tier]


## Returns the distance, in metres, beyond which the trees show their light crown, in the chosen [member tier].
func leaves_draw_distance() -> float:
	return _LEAVES_DRAW_DISTANCE[tier]


## Returns how many street lamps near the camera may be real lights at night in the chosen [member tier]. The others
## only show their glow, see [NightLights].
func street_lights() -> int:
	return _STREET_LIGHTS[tier]


## Returns whether the ground may use the shader that hides its tiling and gives it relief, see [GroundDetail].
func ground_detail() -> bool:
	return tier == Tier.HIGH


## Returns whether the rain may leave puddles on the streets, see [Puddles].
func puddles() -> bool:
	return tier != Tier.LOW


## Returns whether the windows may reflect the nearby streets through reflection probes in the chosen [member tier].
## Without them they reflect only the sky.
func local_reflections() -> bool:
	return tier == Tier.HIGH


## Returns whether the sun casts shadows in the chosen [member tier] unless the visitor decides, see [GraphicsOptions].
func sun_shadows() -> bool:
	return tier != Tier.LOW


## Returns whether the visitor can turn the shadows of the sun on and off. On high Sky3D decides, because it turns them
## on again whenever the sun is up.
func has_shadow_choice() -> bool:
	return tier != Tier.HIGH


## Returns how far from the camera, in metres, the sun casts shadows on the street in the chosen [member tier].
func street_shadow_distance() -> float:
	return _STREET_SHADOW_DISTANCE[tier]


## Returns the longest side, in pixels, that textures downloaded at run time may have in the chosen [member tier].
func texture_max_size() -> int:
	match tier:
		Tier.HIGH:
			return _HIGH_TEXTURE_SIZE
		Tier.MEDIUM:
			return _MEDIUM_TEXTURE_SIZE
		_:
			return _LOW_TEXTURE_SIZE


## Lightens [param world] for the chosen [member tier] and returns the node that holds its sky. The richest tier
## keeps everything and returns [param sky]. The other tiers replace [param sky] with a lighter background, keep
## [param sun] as the only light and hide [param flare]. The Android app keeps the antialiasing of the project, because
## a change at run time makes the driver compile every pipeline again.
func apply(world: Node3D, sky: Sky3D, sun: DirectionalLight3D, flare: SunFlare) -> WorldEnvironment:
	if not OS.has_feature("mobile"):
		world.get_viewport().msaa_3d = _MSAA[tier]
	world.get_viewport().mesh_lod_threshold = _MESH_ERROR[tier]
	if tier == Tier.HIGH:
		return sky
	flare.visible = false
	flare.set_physics_process(false)
	var environment: Environment = _plain_environment()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = SkyPalette.day().ambient
	environment.ambient_light_energy = SkyPalette.DAY_AMBIENT_ENERGY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = _TONEMAP_EXPOSURE
	environment.tonemap_white = _TONEMAP_WHITE
	var background: WorldEnvironment = WorldEnvironment.new()
	background.environment = environment
	sun.reparent(world)
	sun.light_energy = SkyPalette.SUN_ENERGY
	sun.shadow_enabled = sun_shadows()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = street_shadow_distance()
	world.remove_child(sky)
	sky.queue_free()
	background.add_child(LightSky.new())
	world.add_child(background)
	return background


func _plain_environment() -> Environment:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = SkyPalette.day().flat
	return environment


func _detect(storage: BrowserStorage) -> Tier:
	var forced: String = _forced_name()
	if _TIER_NAMES.has(forced):
		return _TIER_NAMES[forced]
	var chosen: String = storage.get_item(QUALITY_KEY)
	if _TIER_NAMES.has(chosen):
		return _TIER_NAMES[chosen]
	if OS.has_feature("mobile") or (OS.has_feature("web") and DisplayServer.is_touchscreen_available()):
		return Tier.MEDIUM
	return Tier.HIGH


func _forced_name() -> String:
	if not OS.has_feature("web"):
		return ""
	return str(JavaScriptBridge.eval(_QUALITY_QUERY, true)).to_lower()
