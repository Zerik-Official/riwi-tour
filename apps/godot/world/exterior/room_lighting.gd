## Render layers that keep apart the light of the rooms and the one of the street. The lamps inside the campus carry only
## the layer of the rooms in their cull mask, and the sun leaves the rooms out while it casts no shadows, because then it
## would go through the roof.
class_name RoomLighting
extends RefCounted

const _LAYER: int = 2
const _STREET_LAYER: int = 1
const _INDOOR_LAYER: int = 3
const _EVERY_LAYER: int = 0xFFFFF


## Lets the lamps of the rooms light every mesh under [param root], itself included.
static func receive(root: Node) -> void:
	if root is VisualInstance3D:
		(root as VisualInstance3D).set_layer_mask_value(_LAYER, true)
	for mesh: VisualInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		mesh.set_layer_mask_value(_LAYER, true)


## Marks every mesh under [param root] as indoors, for [method limit_sun].
static func mark_indoors(root: Node) -> void:
	for mesh: VisualInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		mesh.set_layer_mask_value(_STREET_LAYER, false)
		mesh.set_layer_mask_value(_INDOOR_LAYER, true)


## Lets [param sun] light the rooms only while it casts shadows.
static func limit_sun(sun: DirectionalLight3D) -> void:
	sun.light_cull_mask = _EVERY_LAYER if sun.shadow_enabled else 1 << (_STREET_LAYER - 1)
