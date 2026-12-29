## Render layer lit by the lamps inside the campus. Those lamps carry only this layer in their cull mask.
class_name RoomLighting
extends RefCounted

const _LAYER: int = 2


## Lets the lamps of the rooms light every mesh under [param root], itself included.
static func receive(root: Node) -> void:
	if root is VisualInstance3D:
		(root as VisualInstance3D).set_layer_mask_value(_LAYER, true)
	for mesh: VisualInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		mesh.set_layer_mask_value(_LAYER, true)
