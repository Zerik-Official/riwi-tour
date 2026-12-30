## A part of the exterior kept in a model of its own, loaded only while the visitor is near it.
##
## [member bounds] is the box the model fills, in the coordinates of the exterior. [ExteriorLevel] starts loading the
## model in the background once the camera comes within [member load_distance] of the box and frees it again once the
## camera is farther than [member unload_distance], so the two distances keep it from loading and freeing at the edge.
class_name ExteriorRegion
extends Resource

## The model of the region, a glTF scene exported from Blender or a scene that instances one with its lights.
@export_file("*.gltf", "*.tscn") var scene_path: String = ""
## The box the model fills.
@export var bounds: AABB = AABB()
## Distance from [member bounds] at which the model starts loading.
@export var load_distance: float = 150.0
## Distance from [member bounds] past which the model is freed.
@export var unload_distance: float = 220.0
## Whether it is the campus itself, still drawn while the visitor is inside it.
@export var is_campus: bool = false


## Returns how far [param point] lies from [member bounds], zero inside it.
func distance_to(point: Vector3) -> float:
	var nearest: Vector3 = point.clamp(bounds.position, bounds.end)
	return point.distance_to(nearest)
