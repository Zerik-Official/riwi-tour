@tool
## Draws many copies of one prop with a single draw per mesh of the prop, and optionally makes them solid.
##
## The prop is instantiated once to read its meshes; every mesh becomes a [MultiMeshInstance3D] that holds one
## instance per entry of [member transforms]. The props come packed in a single mesh, so a field usually costs one draw.
## The copies cast no shadow of the sun: their soft shadow under the lamps is baked into the room, and drawing hundreds of
## chairs and monitors again for every shadow cascade would cost more than the whole room.
class_name PropField
extends Node3D

## Prop whose meshes are repeated.
@export var prop: PackedScene
## Name of the only mesh of the prop to repeat, for the files that hold several. Every mesh when empty.
@export var piece: String = ""
## Where every copy stands, relative to this node.
@export var transforms: Array[Transform3D] = []
## Adds a box collider around each copy so the visitor cannot walk through it.
@export var solid: bool = false

var _bounds: AABB = AABB()
var _generated: Array[Node] = []

## Local box that holds the whole prop; empty before the field is ready.
var bounds: AABB:
	get:
		return _bounds


func _ready() -> void:
	_clear()
	if prop == null or transforms.is_empty():
		return
	var template: Node = prop.instantiate()
	var parts: Array[Dictionary] = []
	_collect(template, Transform3D.IDENTITY, parts)
	template.free()
	for part: Dictionary in parts:
		_add_multimesh(part["mesh"], part["transform"])
		var box: AABB = part["transform"] * part["mesh"].get_aabb()
		_bounds = box if _bounds == AABB() else _bounds.merge(box)
	if solid:
		_add_colliders()


func _clear() -> void:
	for node: Node in _generated:
		node.queue_free()
	_generated.clear()
	_bounds = AABB()


func _collect(node: Node, parent_transform: Transform3D, parts: Array[Dictionary]) -> void:
	var current: Transform3D = parent_transform
	if node is Node3D:
		current = parent_transform * (node as Node3D).transform
	var is_wanted: bool = piece.is_empty() or node.name == piece
	if is_wanted and node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		parts.append({"mesh": (node as MeshInstance3D).mesh, "transform": current})
	for child: Node in node.get_children():
		_collect(child, current, parts)


func _add_multimesh(mesh: Mesh, mesh_transform: Transform3D) -> void:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i: int in transforms.size():
		multimesh.set_instance_transform(i, transforms[i] * mesh_transform)
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	_generated.append(instance)


func _add_colliders() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Colliders"
	add_child(body)
	_generated.append(body)
	for instance_transform: Transform3D in transforms:
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = _bounds.size * instance_transform.basis.get_scale().abs()
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = shape
		collider.transform = Transform3D(
			instance_transform.basis.orthonormalized(), instance_transform * _bounds.get_center()
		)
		body.add_child(collider)
