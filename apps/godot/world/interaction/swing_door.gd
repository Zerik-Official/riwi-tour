@tool
## Door whose leaves turn on their hinges when the visitor opens or closes it.
##
## The leaves are the nodes named [code]Leaf*[/code] of the child [code]Model[/code], with their origin on the hinge. In
## a double door every second leaf turns the opposite way. A leaf is solid while it is still and lets the visitor
## through while it moves, so nobody gets trapped behind it. The nodes named [code]Fixed*[/code] are leaves that never open.
class_name SwingDoor
extends Interactable

const _LEAF_PATTERN: String = "Leaf*"
const _FIXED_PATTERN: String = "Fixed*"

## Emitted when the visitor sets it moving.
signal moved(is_open: bool)
## Emitted when the leaves reach the end of their turn.
signal settled(is_open: bool)

## Turn of the open leaf around the vertical axis.
@export_range(-180.0, 180.0, 1.0, "suffix:°") var open_degrees: float = 90.0:
	set(value):
		open_degrees = value
		if is_node_ready():
			_pose()
## Whether the door stands open when the scene loads.
@export var starts_open: bool = false:
	set(value):
		starts_open = value
		_is_open = value
		if is_node_ready():
			_pose()
## Whether the leaves stop the visitor while they are still.
@export var is_solid: bool = true
## Time the leaves take to open or close.
@export_range(0.1, 3.0, 0.05, "suffix:s") var swing_seconds: float = 0.9

## Whether the visitor cannot use the door for now.
var is_locked: bool = false

var _is_open: bool = false
var _opening: float = 0.0
var _leaves: Array[Node3D] = []
var _shapes: Array[CollisionShape3D] = []
var _tween: Tween = null

## Whether the door is open or on its way to it.
var is_open: bool:
	get:
		return _is_open


func _ready() -> void:
	super()
	for leaf: Node in $Model.find_children(_LEAF_PATTERN, "MeshInstance3D"):
		_leaves.append(leaf)
		if is_solid and not Engine.is_editor_hint():
			_add_collider(leaf)
	if not Engine.is_editor_hint():
		for leaf: Node in $Model.find_children(_FIXED_PATTERN, "MeshInstance3D"):
			_add_body(leaf)
	_pose()


func action_name() -> StringName:
	if is_locked:
		return &""
	return &"door.close" if _is_open else &"door.open"


func interact() -> void:
	_is_open = not _is_open
	moved.emit(_is_open)
	_set_blocking(false)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_turn, _opening, 1.0 if _is_open else 0.0, swing_seconds)
	_tween.finished.connect(_settle)


func _pose() -> void:
	_turn(1.0 if _is_open else 0.0)


func _turn(opening: float) -> void:
	_opening = opening
	for i: int in _leaves.size():
		_leaves[i].rotation.y = deg_to_rad(open_degrees) * opening * (1.0 if i % 2 == 0 else -1.0)


func _settle() -> void:
	_set_blocking(true)
	settled.emit(_is_open)


func _set_blocking(is_blocking: bool) -> void:
	for shape: CollisionShape3D in _shapes:
		shape.set_deferred(&"disabled", not is_blocking)


func _add_collider(leaf: MeshInstance3D) -> void:
	_shapes.append(_add_body(leaf))


func _add_body(leaf: MeshInstance3D) -> CollisionShape3D:
	var bounds: AABB = leaf.get_aabb()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = bounds.size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position = bounds.get_center()
	var body: AnimatableBody3D = AnimatableBody3D.new()
	body.sync_to_physics = false
	body.add_child(shape)
	leaf.add_child(body)
	return shape
