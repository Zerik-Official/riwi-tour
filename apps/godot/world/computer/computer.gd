@tool
## A computer the visitor can walk up to and use, see [ComputerFocus].
##
## The scene is reusable: place it in any room and give it the [member device_id] the backend knows it by. Two
## computers with the same id are reported as a configuration warning in the editor and as an error when the game starts.
## A computer that is off shows a dark screen and cannot be used.
class_name Computer
extends Node3D

const GROUP: StringName = &"computers"

## Emitted when the visitor enters or leaves the interaction area, or when the computer is switched on or off.
signal availability_changed(computer: Computer)

## Stable id of the computer, the same one the backend uses.
@export var device_id: String = "":
	set(value):
		device_id = value
		if is_inside_tree():
			update_configuration_warnings()
## Id of the screen of this computer in the catalog, see [DisplayScreen].
@export var screen_id: String = ""
## Whether the computer is on. The backend decides it, see [member DisplayScreen.is_on].
@export var is_on: bool = true:
	set(value):
		if is_on == value:
			return
		is_on = value
		if is_inside_tree():
			_apply_power()
			availability_changed.emit(self)

var _visitor_is_near: bool = false

@onready var _area: Area3D = $InteractionArea
@onready var _focus_point: Marker3D = $FocusPoint
@onready var _screen: DisplayScreen = $Screen

## Where the camera stands, looking at the screen, while the visitor uses the computer.
var focus_transform: Transform3D:
	get:
		return _focus_point.global_transform

## [code]true[/code] when the visitor stands in the interaction area and the computer is on.
var is_available: bool:
	get:
		return _visitor_is_near and is_on


func _ready() -> void:
	add_to_group(GROUP)
	if Engine.is_editor_hint():
		update_configuration_warnings()
		return
	_screen.screen_id = screen_id
	if _count_with_id() > 1:
		push_error("[Computer] the id '%s' is used by more than one computer" % device_id)
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	_apply_power()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if device_id.is_empty():
		warnings.append("device_id is empty: the backend cannot tell this computer apart.")
	elif _count_with_id() > 1:
		warnings.append("Another computer uses the id '%s'. Every computer needs its own." % device_id)
	return warnings


func _count_with_id() -> int:
	var count: int = 0
	for other: Node in get_tree().get_nodes_in_group(GROUP):
		if other is Computer and (other as Computer).device_id == device_id:
			count += 1
	return count


func _on_body_entered(body: Node3D) -> void:
	if body is Visitor:
		_visitor_is_near = true
		availability_changed.emit(self)


func _on_body_exited(body: Node3D) -> void:
	if body is Visitor:
		_visitor_is_near = false
		availability_changed.emit(self)


func _apply_power() -> void:
	if _screen != null and _screen.get_script() != null and not Engine.is_editor_hint():
		_screen.set_on(is_on)
