## Controls of [GraphicsOptions]: the resolution of the 3D world, the shadows and the frame counter with its place. It is
## part of the [SettingsPanel] and of the [DebugOverlay].
class_name GraphicsPanel
extends VBoxContainer

const _ROW_HEIGHT: float = 40.0
const _PLACE_SIZE: Vector2 = Vector2(0, 30)
const _PLACE_COLUMNS: int = 3
## Index of the empty cell in the middle of the places.
const _MIDDLE: int = 4

## Quality that the world was loaded with. It stays the same until the world is loaded again.
var _quality: RenderQuality = RenderQuality.new(BrowserStorage.new())
var _shadows: CheckButton
var _counter: CheckButton
var _places: GridContainer


func _ready() -> void:
	add_theme_constant_override(&"separation", 6)
	_add_heading(&"graphics.resolution")
	_add_scales()
	_shadows = _add_switch(&"graphics.shadows", GraphicsOptions.shared().set_shadows)
	_shadows.visible = _quality.has_shadow_choice()
	_counter = _add_switch(&"graphics.counter", GraphicsOptions.shared().set_counter_visible)
	_add_places()
	GraphicsOptions.shared().changed.connect(_refresh)
	_refresh()


func _add_heading(text: StringName) -> void:
	var heading: Label = Label.new()
	heading.theme_type_variation = &"HeadingLabel"
	heading.text = text
	add_child(heading)


func _add_switch(text: StringName, on_toggled: Callable) -> CheckButton:
	var switch: CheckButton = CheckButton.new()
	switch.text = text
	switch.focus_mode = Control.FOCUS_NONE
	switch.custom_minimum_size.y = _ROW_HEIGHT
	switch.toggled.connect(on_toggled)
	add_child(switch)
	return switch


func _add_scales() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var group: ButtonGroup = ButtonGroup.new()
	for scale_choice: float in GraphicsOptions.SCALES:
		var button: Button = _option(group)
		button.text = "%d %%" % roundi(scale_choice * 100.0)
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.custom_minimum_size.y = _ROW_HEIGHT
		button.button_pressed = is_equal_approx(scale_choice, GraphicsOptions.shared().scale)
		button.pressed.connect(func() -> void: GraphicsOptions.shared().scale = scale_choice)
		row.add_child(button)
	add_child(row)


func _add_places() -> void:
	_places = GridContainer.new()
	_places.columns = _PLACE_COLUMNS
	var group: ButtonGroup = ButtonGroup.new()
	for place: StringName in GraphicsOptions.PLACES:
		if _places.get_child_count() == _MIDDLE:
			_places.add_child(Control.new())
		var button: Button = _option(group)
		button.custom_minimum_size = _PLACE_SIZE
		button.text = "graphics.place.%s" % place
		button.set_meta(&"place", place)
		button.pressed.connect(func() -> void: GraphicsOptions.shared().counter_place = place)
		_places.add_child(button)
	add_child(_places)


func _option(group: ButtonGroup) -> Button:
	var button: Button = Button.new()
	button.theme_type_variation = &"ToggleButton"
	button.toggle_mode = true
	button.button_group = group
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


func _refresh() -> void:
	var options: GraphicsOptions = GraphicsOptions.shared()
	_shadows.set_pressed_no_signal(options.shadows(_quality.sun_shadows()))
	_counter.set_pressed_no_signal(not options.counter_place.is_empty())
	_places.visible = not options.counter_place.is_empty()
	for button: Node in _places.get_children():
		if button is Button:
			(button as Button).set_pressed_no_signal(button.get_meta(&"place") == options.counter_place)
