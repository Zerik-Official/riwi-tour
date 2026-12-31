## Graphics that the visitor can change while the experience runs, on top of the tier of [RenderQuality]: how many
## pixels the 3D world is drawn with, the shadows of the sun and the frame counter. They are kept in the storage.
class_name GraphicsOptions
extends RefCounted

## Emitted when an option changes, so the world can apply it.
signal changed

## Corners and sides where the frame counter can be, in reading order. An empty place hides it.
const PLACES: Array[StringName] = [
	&"top_left", &"top", &"top_right", &"left", &"right", &"bottom_left", &"bottom", &"bottom_right",
]
## Shares of the screen resolution that the world can be drawn with.
const SCALES: Array[float] = [0.5, 0.67, 0.8, 1.0]
const SCALE_KEY: String = "riwi_graphics_scale"
const SHADOWS_KEY: String = "riwi_graphics_shadows"
const COUNTER_KEY: String = "riwi_fps_place"

const _ON: String = "on"
const _OFF: String = "off"
const _DEFAULT_PLACE: StringName = &"left"
## Short side, in pixels, that a phone draws the world with unless the visitor chooses another.
const _PHONE_SIDE: float = 720.0
## On phones the largest scale stays just under the whole screen: at exactly 1 the renderer takes another path and the
## driver has to compile every pipeline again.
const _PHONE_FULL: float = 0.99

static var _shared: GraphicsOptions

var _storage: BrowserStorage

## Share of the screen resolution, one of [constant SCALES].
var scale: float:
	get:
		var saved: float = _storage.get_item(SCALE_KEY).to_float()
		return saved if saved in SCALES else _default_scale()
	set(value):
		_storage.set_item(SCALE_KEY, str(value))
		changed.emit()

## Place of the frame counter, one of [constant PLACES], or empty while it is hidden.
var counter_place: StringName:
	get:
		var saved: StringName = StringName(_storage.get_item(COUNTER_KEY))
		return saved if saved in PLACES else &""
	set(value):
		_storage.set_item(COUNTER_KEY, value)
		changed.emit()


func _init(storage: BrowserStorage) -> void:
	_storage = storage


## Returns the options that the whole game shares.
static func shared() -> GraphicsOptions:
	if _shared == null:
		_shared = GraphicsOptions.new(BrowserStorage.new())
	return _shared


## Returns whether the sun casts shadows: what the visitor chose, or [param by_default].
func shadows(by_default: bool) -> bool:
	var saved: String = _storage.get_item(SHADOWS_KEY)
	return by_default if saved.is_empty() else saved == _ON


## Turns the shadows of the sun on or off.
func set_shadows(are_on: bool) -> void:
	_storage.set_item(SHADOWS_KEY, _ON if are_on else _OFF)
	changed.emit()


## Shows the frame counter where it was first placed, or hides it.
func set_counter_visible(is_shown: bool) -> void:
	counter_place = _DEFAULT_PLACE if is_shown else &""


## Draws the 3D world of [param viewport] with the chosen resolution. The interface keeps the one of the screen.
func apply_scale(viewport: Viewport) -> void:
	viewport.scaling_3d_scale = minf(scale, _PHONE_FULL) if OS.has_feature("mobile") else scale


func _default_scale() -> float:
	if not OS.has_feature("mobile"):
		return 1.0
	var size: Vector2i = DisplayServer.screen_get_size()
	return scale_for(minf(size.x, size.y))


## Returns the largest of [constant SCALES] that draws a screen whose short side has [param pixels] with no more than a
## phone can take, or the smallest one.
static func scale_for(pixels: float) -> float:
	var chosen: float = SCALES[0]
	for candidate: float in SCALES:
		if pixels * candidate <= _PHONE_SIDE * 1.02:
			chosen = candidate
	return chosen
