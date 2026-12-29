## Repeats the few tree models of [code]street_trees.glb[/code] wherever a street has a tree.
##
## The exported streets carry an empty node [code]Tree_<model>_<n>[/code] on the foot of every tree. The trees of the
## same model that stand in the same square of [constant _CELL] metres are drawn together, near the camera with all their
## leaves and farther away with the light crown of the model.
class_name StreetTrees
extends RefCounted

const _MODELS: PackedScene = preload("res://world/exterior/models/street_trees.glb")
const _MARKER_PATTERN: String = "Tree_*"
const _CELL: float = 30.0
const _RANGE_MARGIN: float = 4.0


## Plants the trees marked under [param model]. Beyond [param leaves_distance] metres they show their light crown.
static func plant(model: Node3D, leaves_distance: float) -> void:
	var groups: Dictionary[String, Array] = {}
	for marker: Node3D in model.find_children(_MARKER_PATTERN, "Node3D", true, false):
		var stand: Transform3D = _transform_in(model, marker)
		var cell: Vector2i = Vector2i(floori(stand.origin.x / _CELL), floori(stand.origin.z / _CELL))
		var key: String = "%s_%d_%d" % [marker.name.get_slice("_", 1), cell.x, cell.y]
		groups.get_or_add(key, []).append(stand)
	if groups.is_empty():
		return
	var templates: Node = _MODELS.instantiate()
	FoliageWind.sway(templates)
	for key: String in groups:
		var name: String = key.get_slice("_", 0)
		var stands: Array = groups[key]
		_draw(model, templates.get_node("%s_Trunk" % name), stands)
		var leaves: MultiMeshInstance3D = _draw(model, templates.get_node("%s_Leaves" % name), stands)
		leaves.visibility_range_end = leaves_distance
		leaves.visibility_range_end_margin = _RANGE_MARGIN
		var far: MultiMeshInstance3D = _draw(model, templates.get_node("%s_Far" % name), stands)
		far.visibility_range_begin = leaves_distance
		far.visibility_range_begin_margin = _RANGE_MARGIN
	templates.free()


## Stops drawing the trees planted in [param model] beyond [param distance] metres; zero draws them at any distance.
static func limit(model: Node3D, distance: float) -> void:
	for piece: String in ["Trunk", "Far"]:
		DrawDistance.apply(model, distance, _RANGE_MARGIN, "Planted*_%s*" % piece)


static func _draw(model: Node3D, piece: MeshInstance3D, stands: Array) -> MultiMeshInstance3D:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = piece.mesh
	multimesh.instance_count = stands.size()
	for i: int in stands.size():
		multimesh.set_instance_transform(i, stands[i])
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.name = "Planted%s" % piece.name
	instance.multimesh = multimesh
	instance.material_override = piece.get_surface_override_material(0)
	model.add_child(instance, true)
	return instance


static func _transform_in(model: Node3D, marker: Node3D) -> Transform3D:
	var result: Transform3D = marker.transform
	var parent: Node = marker.get_parent()
	while parent != model:
		result = (parent as Node3D).transform * result
		parent = parent.get_parent()
	return result
