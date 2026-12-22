## Hides geometry beyond a distance from the camera. The web renderer has no occlusion culling, so a mesh hidden behind
## buildings is still drawn while it lies in front of the camera; a visibility range skips it once it is far enough.
class_name DrawDistance
extends RefCounted


## Stops drawing every [GeometryInstance3D] under [param root] whose name matches [param pattern] when the centre of its
## box is farther than [param distance] metres from the camera. [param margin] metres of hysteresis keep a mesh near
## that limit from flickering.
static func apply(root: Node, distance: float, margin: float, pattern: String = "*") -> void:
	for geometry: GeometryInstance3D in root.find_children(pattern, "GeometryInstance3D", true, false):
		geometry.visibility_range_end = distance
		geometry.visibility_range_end_margin = margin
