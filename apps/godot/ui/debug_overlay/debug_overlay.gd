## Developer menu toggled with the [code]toggle_debug[/code] action (F1).
## On the web it is also toggled by a [code]{type: "riwi:toggle-debug"}[/code] message from the page of the same
## origin, which is how touch devices without a keyboard open it.
##
## It changes the weather and the time with [DebugSkyPanel], lets the visitor fly with [DebugFlightPanel], also with the V
## key, and lists one button per teleport destination, set with [method set_teleports]; F2, F3... press those in order
## while the menu is open. The state of the experience, see [DebugReport], unfolds at the bottom.
class_name DebugOverlay
extends CanvasLayer

const _TOGGLE_MESSAGE: String = "riwi:toggle-debug"
const _ICON_PATH: String = "res://ui/theme/textures/icon_%s.png"
const _MARGIN: float = 14.0

## Emitted when a teleport button or its F-key is pressed, with the id given to [method set_teleports].
signal teleport_requested(destination: StringName)

@onready var _root: Control = $Root
@onready var _panel: PanelContainer = $Root/Panel
@onready var _content: VBoxContainer = $Root/Panel/Layout/Scroll/Content
@onready var _sky: DebugSkyPanel = $Root/Panel/Layout/Scroll/Content/Sky
@onready var _flight: DebugFlightPanel = $Root/Panel/Layout/Scroll/Content/Flight
@onready var _teleports: HBoxContainer = $Root/Panel/Layout/Scroll/Content/Places/Content/Teleports
@onready var _status_toggle: Button = $Root/Panel/Layout/Scroll/Content/StatusToggle
@onready var _status: Label = $Root/Panel/Layout/Scroll/Content/Status
@onready var _fps: Label = $Root/Panel/Layout/Header/Fps
@onready var _close: Button = $Root/Panel/Layout/Header/Close

var _report: DebugReport = DebugReport.new()
var _message_callback: JavaScriptObject
var _destinations: Dictionary[StringName, StringName] = {}


func _ready() -> void:
	UiTranslations.ensure_registered()
	visible = false
	set_process(false)
	_status.visible = false
	_status_toggle.toggled.connect(_status.set_visible)
	_close.pressed.connect(toggle)
	_root.resized.connect(_fit_height)
	_content.minimum_size_changed.connect(_fit_height)
	_fit_height()
	if OS.has_feature("web"):
		_message_callback = JavaScriptBridge.create_callback(_on_page_message)
		JavaScriptBridge.get_interface("window").addEventListener("message", _message_callback)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_list_teleports()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_debug"):
		toggle()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		_press_key((event as InputEventKey).keycode)


## Shows the menu, with the mouse free to use it, when it is hidden and hides it otherwise.
func toggle() -> void:
	visible = not visible
	set_process(visible)
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_refresh()


func _process(_delta: float) -> void:
	_refresh()


## Connects the menu to the visitor, the session and the sky it reports on and changes.
func bind(visitor: Visitor, session: ExperienceSession, environment: EnvironmentSync) -> void:
	_report.visitor = visitor
	_report.session = session
	_report.environment = environment
	_sky.bind(environment)
	_flight.bind(visitor)


## Lists one teleport button per entry of [param destinations], which maps an id to the text of its button, or to its key
## in [UiTranslations].
func set_teleports(destinations: Dictionary[StringName, StringName]) -> void:
	_destinations = destinations
	_list_teleports()


## Connects the overlay to the analytics session whose identity and connection it reports.
func bind_analytics(analytics: AnalyticsSession) -> void:
	_report.analytics = analytics


## Adds the revision, the loaded logos and the last refresh of [param wall] to the overlay.
func bind_partners(wall: PartnerWall) -> void:
	_report.partner_wall = wall


## Adds the revision of the catalog of screens and the state of its last refresh to the overlay.
func bind_displays(director: DisplayDirector) -> void:
	_report.displays = director


func _press_key(key: Key) -> void:
	var is_flying: bool = _report.visitor != null and _report.visitor.is_flying
	var index: int = key - KEY_F2
	if key == KEY_V and (visible or is_flying):
		_flight.toggle()
	elif visible and index >= 0 and index < _destinations.size():
		teleport_requested.emit(_destinations.keys()[index])
	else:
		return
	get_viewport().set_input_as_handled()


func _list_teleports() -> void:
	for button: Node in _teleports.get_children():
		button.free()
	for id: StringName in _destinations:
		var button: Button = Button.new()
		button.text = "F%d · %s" % [_teleports.get_child_count() + 2, tr(_destinations[id])]
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.theme_type_variation = &"ToggleButton"
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		if ResourceLoader.exists(_ICON_PATH % id):
			button.icon = load(_ICON_PATH % id)
			button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			button.add_theme_constant_override(&"icon_max_width", 20)
		button.pressed.connect(teleport_requested.emit.bind(id))
		_teleports.add_child(button)


## Makes the menu as tall as what it holds, or as the screen when it does not fit; the rest is reached by scrolling.
func _fit_height() -> void:
	var needed: float = _panel.get_combined_minimum_size().y + _content.get_combined_minimum_size().y
	_panel.size.y = minf(needed, _root.size.y - _MARGIN * 2.0)


func _on_page_message(arguments: Array) -> void:
	var event: JavaScriptObject = arguments[0]
	var origin: String = str(JavaScriptBridge.eval("window.location.origin", true))
	if str(event.origin) != origin or not event.data is JavaScriptObject:
		return
	var data: JavaScriptObject = event.data
	if str(data.type) == _TOGGLE_MESSAGE:
		toggle()


func _refresh() -> void:
	_fps.text = "%d FPS" % Engine.get_frames_per_second()
	_sky.refresh()
	_flight.refresh()
	if _status.visible:
		_status.text = "\n".join(_report.lines())
