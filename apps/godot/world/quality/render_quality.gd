## Chooses how much work the renderer is given and applies it to the world.
##
## The Sky3D shader reads the time and the sun direction, so its radiance map is redrawn every frame, and some mobile
## GPUs lose the WebGL context or crash while they draw it. The medium and low tiers therefore replace Sky3D with a
## lighter background and stop the day cycle at the current time.
##
## The tier comes, in order, from the [code]quality[/code] query parameter of the page URL, from
## [constant QUALITY_KEY] in the browser storage, which the visitor sets on the page and the page sets to
## [code]low[/code] after a WebGL context loss, and finally from the device: touch devices on the web start in
## [constant Tier.MEDIUM] and everything else in [constant Tier.HIGH].
##
## The lighter tiers also shrink the textures downloaded at run time and drop the emission of decorative surfaces,
## see [method texture_max_size] and [method emission_scale].
class_name RenderQuality
extends RefCounted

## Rendering profiles, from the richest to the lightest.
enum Tier { HIGH, MEDIUM, LOW }

## Storage key holding the chosen tier as [code]high[/code], [code]medium[/code] or [code]low[/code].
const QUALITY_KEY: String = "riwi_graphics_quality"

const _TIER_NAMES: Dictionary[String, Tier] = {"high": Tier.HIGH, "medium": Tier.MEDIUM, "low": Tier.LOW}
const _QUALITY_QUERY: String = "new URLSearchParams(window.location.search).get('quality') || ''"
const _SKY_TOP_COLOR: Color = Color(0.3, 0.52, 0.85)
const _SKY_HORIZON_COLOR: Color = Color(0.66, 0.79, 0.93)
const _GROUND_BOTTOM_COLOR: Color = Color(0.32, 0.36, 0.42)
const _FLAT_SKY_COLOR: Color = Color(0.62, 0.78, 0.95)
const _AMBIENT_COLOR: Color = Color(0.56, 0.62, 0.72)
const _AMBIENT_ENERGY: float = 0.9
const _SUN_ENERGY: float = 1.4
const _HIGH_TEXTURE_SIZE: int = 1024
const _MEDIUM_TEXTURE_SIZE: int = 512
const _LOW_TEXTURE_SIZE: int = 256

## Profile chosen for this device.
var tier: Tier


func _init(storage: BrowserStorage) -> void:
	tier = _detect(storage)


## Returns the storage name of [member tier], as accepted by [constant QUALITY_KEY].
func tier_name() -> String:
	return _TIER_NAMES.find_key(tier)


## Returns the longest side, in pixels, that textures downloaded at run time may have in the chosen [member tier].
func texture_max_size() -> int:
	match tier:
		Tier.HIGH:
			return _HIGH_TEXTURE_SIZE
		Tier.MEDIUM:
			return _MEDIUM_TEXTURE_SIZE
		_:
			return _LOW_TEXTURE_SIZE


## Returns the multiplier of the emission of decorative surfaces: full strength in the richest tier and none in the
## lighter ones.
func emission_scale() -> float:
	return 1.0 if tier == Tier.HIGH else 0.0


## Lightens [param world] for the chosen [member tier]. The richest tier changes nothing. The other tiers replace
## [param sky] with a lighter background, keep [param sun] as the only light and hide [param flare].
func apply(world: Node3D, sky: Sky3D, sun: DirectionalLight3D, flare: SunFlare) -> void:
	if tier == Tier.HIGH:
		return
	flare.visible = false
	flare.set_physics_process(false)
	var environment: Environment = _procedural_environment() if tier == Tier.MEDIUM else _flat_environment()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = _AMBIENT_COLOR
	environment.ambient_light_energy = _AMBIENT_ENERGY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	var background: WorldEnvironment = WorldEnvironment.new()
	background.environment = environment
	sun.reparent(world)
	sun.light_energy = _SUN_ENERGY
	sun.shadow_enabled = tier == Tier.MEDIUM
	world.remove_child(sky)
	sky.queue_free()
	world.add_child(background)


func _procedural_environment() -> Environment:
	var material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	material.sky_top_color = _SKY_TOP_COLOR
	material.sky_horizon_color = _SKY_HORIZON_COLOR
	material.ground_horizon_color = _SKY_HORIZON_COLOR
	material.ground_bottom_color = _GROUND_BOTTOM_COLOR
	var procedural_sky: Sky = Sky.new()
	procedural_sky.sky_material = material
	procedural_sky.radiance_size = Sky.RADIANCE_SIZE_32
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = procedural_sky
	return environment


func _flat_environment() -> Environment:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = _FLAT_SKY_COLOR
	return environment


func _detect(storage: BrowserStorage) -> Tier:
	var forced: String = _forced_name()
	if _TIER_NAMES.has(forced):
		return _TIER_NAMES[forced]
	var chosen: String = storage.get_item(QUALITY_KEY)
	if _TIER_NAMES.has(chosen):
		return _TIER_NAMES[chosen]
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		return Tier.MEDIUM
	return Tier.HIGH


func _forced_name() -> String:
	if not OS.has_feature("web"):
		return ""
	return str(JavaScriptBridge.eval(_QUALITY_QUERY, true)).to_lower()
