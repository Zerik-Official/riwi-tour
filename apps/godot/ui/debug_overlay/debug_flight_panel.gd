## Switch and speed of the flight of the visitor in the [DebugOverlay].
class_name DebugFlightPanel
extends PanelContainer

var _visitor: Visitor

@onready var _toggle: Button = $Content/Toggle
@onready var _hint: Label = $Content/Hint
@onready var _speed: HSlider = $Content/Speed/Slider
@onready var _speed_value: Label = $Content/Speed/Value


func _ready() -> void:
	if DisplayServer.is_touchscreen_available():
		_hint.text = "debug.fly_hint_touch"
	_toggle.toggled.connect(_set_flying)
	_speed.value_changed.connect(_set_speed)


## Sets who flies.
func bind(visitor: Visitor) -> void:
	_visitor = visitor
	refresh()


## Starts the flight, or ends it and lets the visitor fall to the ground.
func toggle() -> void:
	_set_flying(_visitor != null and not _visitor.is_flying)


## Shows whether the visitor flies now and how fast.
func refresh() -> void:
	if _visitor == null:
		return
	_toggle.set_pressed_no_signal(_visitor.is_flying)
	_toggle.text = "debug.fly_on" if _visitor.is_flying else "debug.fly"
	_speed.set_value_no_signal(_visitor.fly_speed)
	_speed_value.text = "%d m/s" % roundi(_visitor.fly_speed)


func _set_flying(is_flying: bool) -> void:
	if _visitor != null:
		_visitor.is_flying = is_flying
		refresh()


func _set_speed(value: float) -> void:
	if _visitor != null:
		_visitor.fly_speed = value
		refresh()
