@tool
## Something of the world the visitor acts on by looking at it from close, see [InteractionDirector].
##
## Subclasses say what the action is with [method action_name] and carry it out in [method interact].
class_name Interactable
extends Node3D

const GROUP: StringName = &"interactables"

## Point the visitor has to look at, relative to this node.
@export var focus_offset: Vector3 = Vector3.ZERO
## Distance on the ground from which the visitor can act.
@export_range(0.5, 5.0, 0.1, "suffix:m") var reach: float = 2.2

## Point the visitor has to look at, in world space.
var focus_point: Vector3:
	get:
		return global_transform * focus_offset


func _ready() -> void:
	add_to_group(GROUP)


## Key in [UiTranslations] of what the action would do now, or an empty name while nothing can be done.
func action_name() -> StringName:
	return &""


## Whether the action works from [param eye], in world space, whatever the distance.
func is_reachable_from(_eye: Vector3) -> bool:
	return true


## Carries out the action.
func interact() -> void:
	pass
