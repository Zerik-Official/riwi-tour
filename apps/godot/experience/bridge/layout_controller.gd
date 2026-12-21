## Pauses the experience while the page collapses it and resumes it, in the same state, when it expands again.
##
## While collapsed the world stops processing and rendering and the pointer lock and the held actions are released.
## The node itself keeps running, so the analytics connection and its heartbeat are not affected.
class_name LayoutController
extends Node

## Emitted when the experience is collapsed or expanded.
signal collapsed_changed(is_collapsed: bool)

const _HELD_ACTIONS: PackedStringArray = ["move_forward", "move_back", "move_left", "move_right", "jump"]

## Channel with the page that embeds the game.
@export var bridge: PageBridge

var _is_collapsed: bool = false

## [code]true[/code] while the page keeps the experience collapsed.
var is_collapsed: bool:
	get:
		return _is_collapsed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bridge.layout_changed.connect(_on_layout_changed)


func _on_layout_changed(layout: PageBridge.Layout) -> void:
	var collapsed: bool = layout == PageBridge.Layout.COLLAPSED
	if collapsed == _is_collapsed:
		return
	_is_collapsed = collapsed
	get_tree().paused = collapsed
	RenderingServer.render_loop_enabled = not collapsed
	if collapsed:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		for action: String in _HELD_ACTIONS:
			Input.action_release(action)
	collapsed_changed.emit(collapsed)
