## Buttons of the [DebugOverlay] that change the weather and the time of the day, and go back to the real ones.
class_name DebugSkyPanel
extends VBoxContainer

const _ICON_PATH: String = "res://ui/theme/textures/icon_%s.png"
const _ICON_WIDTH: int = 20
const _BUTTON_SIZE: Vector2 = Vector2(78.0, 50.0)

var _environment: EnvironmentSync
var _conditions: Dictionary[EnvironmentSnapshot.Condition, Button] = {}
var _phases: Dictionary[EnvironmentSnapshot.Phase, Button] = {}

@onready var _weather: GridContainer = $Weather/Content/Grid
@onready var _time: GridContainer = $Time/Content/Grid
@onready var _live: Button = $Time/Content/Header/Live


func _ready() -> void:
	for condition: EnvironmentSnapshot.Condition in EnvironmentSnapshot.Condition.values():
		_conditions[condition] = _add_button(_weather, EnvironmentSnapshot.condition_name(condition))
	for phase: EnvironmentSnapshot.Phase in [EnvironmentSnapshot.Phase.DAWN, EnvironmentSnapshot.Phase.DAY,
			EnvironmentSnapshot.Phase.DUSK, EnvironmentSnapshot.Phase.NIGHT]:
		_phases[phase] = _add_button(_time, EnvironmentSnapshot.phase_name(phase))
	_live.pressed.connect(_go_live)


## Sets the sky that the buttons change.
func bind(environment: EnvironmentSync) -> void:
	_environment = environment
	refresh()


## Marks the buttons of the weather and the time shown now.
func refresh() -> void:
	if _environment == null:
		return
	for condition: EnvironmentSnapshot.Condition in _conditions:
		_conditions[condition].set_pressed_no_signal(condition == _environment.condition)
	for phase: EnvironmentSnapshot.Phase in _phases:
		_phases[phase].set_pressed_no_signal(phase == _environment.phase)
	_live.set_pressed_no_signal(not _environment.is_forced)


func _add_button(grid: GridContainer, state: String) -> Button:
	var button: Button = Button.new()
	button.name = state.to_pascal_case()
	button.text = "debug." + state
	button.icon = load(_ICON_PATH % state)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_constant_override(&"icon_max_width", _ICON_WIDTH)
	button.theme_type_variation = &"ToggleButton"
	button.custom_minimum_size = _BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(_force.bind(state))
	grid.add_child(button)
	return button


func _force(state: String) -> void:
	if _environment != null:
		_environment.force(state)
		refresh()


func _go_live() -> void:
	if _environment != null:
		_environment.resume_live()
		refresh()
