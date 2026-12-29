## Mobile touch layer: a virtual joystick on the left half for movement, a look area on the right half
## and a jump button in the bottom-right corner.
## Shown only on touchscreen devices and re-laid out whenever the viewport size changes.
class_name TouchControls
extends CanvasLayer

## Emitted with the look drag delta in screen pixels.
signal look_dragged(drag: Vector2)

## Joystick radius as a fraction of the shortest viewport side.
@export_range(0.05, 0.3, 0.01) var joystick_radius_ratio: float = 0.13
## Distance from the screen edges to the joystick as a fraction of the shortest viewport side.
@export_range(0.0, 0.3, 0.01) var joystick_margin_ratio: float = 0.08
## Jump button diameter as a fraction of the shortest viewport side.
@export_range(0.05, 0.4, 0.01) var jump_button_size_ratio: float = 0.18

@onready var _joystick: VirtualJoystickDX = $Root/MoveJoystick
@onready var _look_area: TouchLookArea = $Root/LookArea
@onready var _jump_button: TouchScreenButton = $JumpButton


func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()
	_look_area.look_dragged.connect(look_dragged.emit)
	get_viewport().size_changed.connect(_layout)
	_layout()


## Shows or hides the controls, as while the visitor uses a computer. They stay hidden on devices without a touchscreen.
func set_controls_visible(is_shown: bool) -> void:
	visible = is_shown and DisplayServer.is_touchscreen_available()
	process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED


func _layout() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var short_side: float = minf(screen.x, screen.y)
	var radius: float = short_side * joystick_radius_ratio
	var margin: float = short_side * joystick_margin_ratio
	var half_width: float = screen.x * 0.5

	_joystick.joystick_radius = radius
	_joystick.thumb_radius = radius * 0.35
	_joystick.size = Vector2(radius, radius) * 2.0
	_joystick.position = Vector2(margin, screen.y - margin - radius * 2.0)
	_joystick.region_x = 0.0
	_joystick.region_y = 0.0
	_joystick.region_w = half_width
	_joystick.region_h = screen.y

	var jump_size: float = short_side * jump_button_size_ratio
	var jump_rect: Rect2 = Rect2(screen - Vector2(margin + jump_size, margin + jump_size), Vector2(jump_size, jump_size))
	_jump_button.position = jump_rect.position
	_jump_button.scale = jump_rect.size / _jump_button.texture_normal.get_size()

	_look_area.set_active_region(Rect2(half_width, 0.0, half_width, screen.y))
	_look_area.set_blocked_regions([jump_rect])
