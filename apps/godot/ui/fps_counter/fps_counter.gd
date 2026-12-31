## Shows the frames per second over the game, in the place chosen in [GraphicsOptions], or nothing.
class_name FpsCounter
extends CanvasLayer

const _MARGIN: int = 16
const _PRESETS: Dictionary[StringName, Control.LayoutPreset] = {
	&"top_left": Control.PRESET_TOP_LEFT, &"top": Control.PRESET_CENTER_TOP, &"top_right": Control.PRESET_TOP_RIGHT,
	&"left": Control.PRESET_CENTER_LEFT, &"right": Control.PRESET_CENTER_RIGHT,
	&"bottom_left": Control.PRESET_BOTTOM_LEFT, &"bottom": Control.PRESET_CENTER_BOTTOM,
	&"bottom_right": Control.PRESET_BOTTOM_RIGHT,
}
const _UPDATE_SECONDS: float = 0.5

var _until_update: float = 0.0

@onready var _panel: PanelContainer = $Panel
@onready var _label: Label = $Panel/Label


func _ready() -> void:
	GraphicsOptions.shared().changed.connect(_place)
	_place()


func _process(delta: float) -> void:
	_until_update -= delta
	if _until_update > 0.0:
		return
	_until_update = _UPDATE_SECONDS
	_label.text = "%d FPS" % Engine.get_frames_per_second()


func _place() -> void:
	var place: StringName = GraphicsOptions.shared().counter_place
	visible = not place.is_empty()
	set_process(visible)
	if visible:
		_panel.set_anchors_and_offsets_preset(_PRESETS[place], Control.PRESET_MODE_MINSIZE, _MARGIN)
