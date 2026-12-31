## Lets the visitor walk up to a [Computer] and use it.
##
## Near a computer that is on, with no wall in between, an [InteractionPrompt] appears. Using it moves the camera in front of the screen,
## freezes the visitor, hides the touch controls, releases the cursor and opens the [ComputerMenu]. Leaving gives
## everything back, with the visitor standing where they were. The flow runs as a [StateMachine]: roaming, entering,
## using and leaving.
class_name ComputerFocus
extends Node

const _SCAN_SECONDS: float = 0.1

## Emitted when the visitor sits at [param computer].
signal computer_opened(computer: Computer)
## Emitted when the visitor leaves [param computer] after [param seconds_open] seconds.
signal computer_closed(computer: Computer, seconds_open: int)
## Emitted when the visitor chooses the registration option of the menu of [param computer].
signal registration_requested(computer: Computer)

## Visitor that is frozen while a computer is used.
@export var visitor: Visitor
## Touch controls that are hidden while a computer is used.
@export var touch_controls: TouchControls
## Hint shown near a computer that is on.
@export var prompt: InteractionPrompt
## Menu shown while a computer is used.
@export var menu: ComputerMenu
## Seconds the camera takes to reach the screen and to come back.
@export_range(0.1, 2.0, 0.05, "suffix:s") var transition_seconds: float = 0.6

var _machine: StateMachine
var _focus_camera: Camera3D
var _nearby: Array[Computer] = []
var _current: Computer = null
var _mouse_mode_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _opened_at_msec: int = 0
var _until_scan: float = 0.0

## Computer the visitor is using, or [code]null[/code].
var current_computer: Computer:
	get:
		return _current

## Name of the running state: [code]roaming[/code], [code]entering[/code], [code]using[/code] or [code]leaving[/code].
var state_name: StringName:
	get:
		return _machine.current_state_name

## Computer the visitor could use right now, or [code]null[/code].
var available_computer: Computer:
	get:
		for computer: Computer in _nearby:
			if LineOfSight.is_clear(visitor, computer.global_position, computer):
				return computer
		return null


func _ready() -> void:
	_focus_camera = Camera3D.new()
	_focus_camera.name = "FocusCamera"
	add_child(_focus_camera)
	_machine = StateMachine.new()
	_machine.name = "UseFlow"
	add_child(_machine)
	_machine.add_state(RoamingState.new(self))
	_machine.add_state(EnteringState.new(self))
	_machine.add_state(UsingState.new(self))
	_machine.add_state(LeavingState.new(self))
	prompt.activated.connect(request_use)
	menu.exit_requested.connect(request_leave)
	menu.registration_requested.connect(func() -> void: registration_requested.emit(_current))



func _process(delta: float) -> void:
	_until_scan -= delta
	if _until_scan <= 0.0:
		_until_scan = _SCAN_SECONDS
		if not _nearby.is_empty():
			refresh_prompt()


## Starts watching the computers of the scene. Call it once the scene is ready.
func start() -> void:
	for node: Node in get_tree().get_nodes_in_group(Computer.GROUP):
		var computer: Computer = node as Computer
		computer.availability_changed.connect(_on_availability_changed)
		_on_availability_changed(computer)
	_machine.start(RoamingState.STATE_NAME)


## Starts using the computer in reach, if any.
func request_use() -> void:
	if _machine.current_state_name == RoamingState.STATE_NAME and available_computer != null:
		_current = available_computer
		_machine.transition_to(EnteringState.STATE_NAME)


## Leaves the computer in use, if any.
func request_leave() -> void:
	if _machine.current_state_name == UsingState.STATE_NAME:
		_machine.transition_to(LeavingState.STATE_NAME)


## Freezes the visitor and moves the camera in front of the screen. Called by [EnteringState].
func begin_use() -> void:
	_mouse_mode_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visitor.controls_enabled = false
	touch_controls.set_controls_visible(false)
	prompt.set_shown(false)
	_focus_camera.fov = visitor.camera.fov
	_focus_camera.global_transform = visitor.camera.global_transform
	_focus_camera.make_current()
	_opened_at_msec = Time.get_ticks_msec()
	computer_opened.emit(_current)


## Gives the camera and the controls back to the visitor. Called by [LeavingState].
func end_use() -> void:
	visitor.camera.make_current()
	visitor.controls_enabled = true
	touch_controls.set_controls_visible(true)
	if _mouse_mode_before == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var seconds_open: int = (Time.get_ticks_msec() - _opened_at_msec) / 1000
	var closed: Computer = _current
	_current = null
	computer_closed.emit(closed, seconds_open)
	refresh_prompt()


## Moves the camera to the screen of the computer in use and calls [param on_done] when it arrives.
func glide_to_screen(on_done: Callable) -> void:
	_glide(_current.focus_transform, on_done)


## Moves the camera back to the eyes of the visitor and calls [param on_done] when it arrives.
func glide_to_visitor(on_done: Callable) -> void:
	_glide(visitor.camera.global_transform, on_done)


func _glide(target: Transform3D, on_done: Callable) -> void:
	var from: Transform3D = _focus_camera.global_transform
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(
		func(weight: float) -> void: _focus_camera.global_transform = from.interpolate_with(target, weight),
		0.0, 1.0, transition_seconds
	)
	tween.finished.connect(on_done)


func _on_availability_changed(computer: Computer) -> void:
	if computer.is_available:
		if not _nearby.has(computer):
			_nearby.append(computer)
	else:
		_nearby.erase(computer)
	refresh_prompt()


## Shows the prompt when the visitor could use a computer right now and hides it otherwise.
func refresh_prompt() -> void:
	prompt.set_shown(_machine != null and _machine.current_state_name == RoamingState.STATE_NAME and available_computer != null)
