## Rotates the visitor body (yaw) and head (pitch) from mouse or touch look input.
## Desktop mouse look captures the cursor on click and releases it with [code]ui_cancel[/code].
class_name VisitorLook
extends Node

## When [code]false[/code] the mouse no longer turns the view; the cursor mode is left as it is.
var is_enabled: bool = true

var _body: Node3D
var _head: Node3D
var _settings: VisitorMovementSettings


## Binds the nodes to rotate and the sensitivity settings. Must be called before any input arrives.
func setup(body: Node3D, head: Node3D, settings: VisitorMovementSettings) -> void:
	_body = body
	_head = head
	_settings = settings


func _unhandled_input(event: InputEvent) -> void:
	if not is_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_view((event as InputEventMouseMotion).screen_relative * _settings.mouse_sensitivity)
	elif event is InputEventMouseButton and event.is_pressed() and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed(&"ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Applies a touch drag delta in screen pixels.
func apply_touch_drag(drag: Vector2) -> void:
	_rotate_view(drag * _settings.touch_sensitivity)


func _rotate_view(delta_radians: Vector2) -> void:
	_body.rotate_y(-delta_radians.x)
	var max_pitch: float = deg_to_rad(_settings.max_pitch_degrees)
	_head.rotation.x = clampf(_head.rotation.x - delta_radians.y, -max_pitch, max_pitch)
