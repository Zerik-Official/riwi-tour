## Tells whether a wall stands between the visitor and something they could act on.
class_name LineOfSight
extends RefCounted

## How close to the point the sight may end: things are mounted on walls, doorways and desks that are solid themselves.
const _TOLERANCE: float = 0.35


## Whether [param visitor] sees [param point] of [param thing]. It is enough to see it straight or over the
## furniture, at the height of the eyes.
static func is_clear(visitor: Visitor, point: Vector3, thing: Node3D) -> bool:
	var eye: Vector3 = visitor.camera.global_position
	return _reaches(visitor, eye, point, thing) or _reaches(visitor, eye, Vector3(point.x, eye.y, point.z), thing)


static func _reaches(visitor: Visitor, eye: Vector3, point: Vector3, thing: Node3D) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, point, 1, [visitor.get_rid()])
	var hit: Dictionary = visitor.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or thing.is_ancestor_of(hit["collider"]):
		return true
	return point.distance_to(hit["position"]) <= _TOLERANCE
