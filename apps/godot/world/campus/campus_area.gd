## Where the roofed parts of the ground floor of the campus are, for whatever changes between the street and the inside.
class_name CampusArea
extends RefCounted

## The wing of Calle 40 and the gallery of Carrera 50.
const _ROOFED: Array[AABB] = [
	AABB(Vector3(-19.6, 0.0, 11.5), Vector3(13.6, 6.0, 29.2)), AABB(Vector3(-62.8, 0.0, 11.5), Vector3(43.2, 6.0, 10.1)),
]


## Whether [param point] of the world is under the roof of the campus.
static func is_roofed(point: Vector3) -> bool:
	return _ROOFED.any(func(box: AABB) -> bool: return box.has_point(point))


## The roofed parts seen from above, each as its smallest x and z and its largest x and z.
static func footprints() -> PackedVector4Array:
	var list: PackedVector4Array = []
	for box: AABB in _ROOFED:
		list.append(Vector4(box.position.x, box.position.z, box.end.x, box.end.z))
	return list
