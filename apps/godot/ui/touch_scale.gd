## Size of the interface on touch screens. It is laid out for a computer, and a phone shrinks it until its text and its
## buttons are too small for a finger, more so in portrait; this enlarges it back to a comfortable size. The controls of
## [TouchControls] keep theirs, because they measure themselves by the screen.
class_name TouchScale
extends RefCounted

## Size, in points of the screen, of one pixel of the interface.
const _POINTS_PER_PIXEL: float = 0.85
## Room that the widest panel needs, in pixels of the interface.
const _NEEDED_WIDTH: float = 460.0


## Keeps the interface of [param window] at a comfortable size as the screen turns. It changes nothing without a touch
## screen.
static func follow(window: Window) -> void:
	if not DisplayServer.is_touchscreen_available():
		return
	var fit: Callable = func() -> void:
		var factor: float = factor_for(window.size, window.content_scale_size, DisplayServer.screen_get_scale())
		if not is_equal_approx(factor, window.content_scale_factor):
			window.content_scale_factor = factor
	window.size_changed.connect(fit)
	fit.call()


## How much to enlarge an interface laid out for [param layout] on a window of [param size] pixels, on a screen with
## [param density] of them per point.
static func factor_for(size: Vector2i, layout: Vector2i, density: float) -> float:
	var shrink: float = minf(float(size.x) / layout.x, float(size.y) / layout.y)
	var pixels: float = size.x / shrink
	return maxf(minf(_POINTS_PER_PIXEL * density / shrink, pixels / _NEEDED_WIDTH), 1.0)
