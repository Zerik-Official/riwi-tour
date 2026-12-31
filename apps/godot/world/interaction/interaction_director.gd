## Offers the visitor the [Interactable] they look at from close and carries it out with the interact action.
##
## The candidates are looked up in their group a few times per second, so the parts of the world that load and unload
## need no registration. What stands behind a wall is left out, and among several the one closest to the centre of the
## view wins. Nothing is offered while the controls of the visitor are frozen, as at a computer.
class_name InteractionDirector
extends Node

const _SCAN_SECONDS: float = 0.1
const _MINIMUM_FACING: float = 0.7

## Visitor who acts.
@export var visitor: Visitor
## Hint that names the action on offer.
@export var prompt: InteractionPrompt

var _target: Interactable = null
var _until_scan: float = 0.0

## What the visitor would act on right now, or [code]null[/code].
var target: Interactable:
	get:
		return _target


func _ready() -> void:
	prompt.activated.connect(request_interaction)


func _process(delta: float) -> void:
	_until_scan -= delta
	if _until_scan <= 0.0:
		_until_scan = _SCAN_SECONDS
		scan()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and is_instance_valid(_target):
		request_interaction()
		get_viewport().set_input_as_handled()


## Acts on the current target, if any.
func request_interaction() -> void:
	if is_instance_valid(_target):
		_target.interact()
		scan()


## Looks again for the target and refreshes the hint.
func scan() -> void:
	_target = _find_target() if visitor.controls_enabled else null
	if _target != null:
		prompt.set_action(_target.action_name())
	prompt.set_shown(_target != null)


func _find_target() -> Interactable:
	var eye: Vector3 = visitor.camera.global_position
	var forward: Vector3 = _flat(-visitor.camera.global_basis.z).normalized()
	var look: Vector3 = -visitor.camera.global_basis.z
	var best: Interactable = null
	var best_aim: float = -1.0
	for node: Node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var candidate: Interactable = node as Interactable
		var offset: Vector3 = _flat(candidate.focus_point - eye)
		if offset.length() > candidate.reach or candidate.action_name().is_empty():
			continue
		if forward.dot(offset.normalized()) <= _MINIMUM_FACING or not candidate.is_reachable_from(eye):
			continue
		var aim: float = look.dot(eye.direction_to(candidate.focus_point))
		if aim > best_aim and LineOfSight.is_clear(visitor, candidate.focus_point, candidate):
			best = candidate
			best_aim = aim
	return best


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
