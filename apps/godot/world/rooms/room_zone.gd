@tool
## A room of the venue: the volume inside which the visitor counts as being in [member room_id].
##
## Give it a box shape that covers the room. The id is the same string the progress keeps as the current room and the
## analytics report as [code]room_id[/code]. Only rooms of the venue have a zone, never streets or corridors.
class_name RoomZone
extends Area3D

const GROUP: StringName = &"room_zones"

## Emitted when the visitor enters the zone.
signal visitor_entered(zone: RoomZone)
## Emitted when the visitor leaves the zone.
signal visitor_exited(zone: RoomZone)

## Stable id of the room.
@export var room_id: String = "":
	set(value):
		room_id = value
		if is_inside_tree():
			update_configuration_warnings()
## Whether the tour counts this room as one the visitor has to enter to complete the experience.
@export var is_required: bool = true


func _ready() -> void:
	add_to_group(GROUP)
	if Engine.is_editor_hint():
		update_configuration_warnings()
		return
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if room_id.is_empty():
		warnings.append("room_id is empty: the analytics cannot tell this room apart.")
	return warnings


func _on_body_entered(body: Node3D) -> void:
	if body is Visitor:
		visitor_entered.emit(self)


func _on_body_exited(body: Node3D) -> void:
	if body is Visitor:
		visitor_exited.emit(self)
