## Where the roofed parts of both floors of the campus are, for whatever changes between the street and the inside.
class_name CampusArea
extends RefCounted

## The wing of Calle 40 and the gallery of Carrera 50.
const _ROOFED: Array[AABB] = [
	AABB(Vector3(-19.6, 0.0, 11.5), Vector3(13.6, 10.0, 29.2)), AABB(Vector3(-62.8, 0.0, 11.5), Vector3(43.2, 10.0, 10.1)),
]

## Height of the upper floor, whose windows look over the streets.
const _UPPER_FLOOR: float = 5.65


## Whether [param point] of the world is under the roof of the campus.
static func is_roofed(point: Vector3) -> bool:
	return _ROOFED.any(func(box: AABB) -> bool: return box.has_point(point))


## Whether [param point] is on the ground floor, from which the streets around are out of view.
static func is_enclosed(point: Vector3) -> bool:
	return point.y < _UPPER_FLOOR and is_roofed(point)


## The roofed parts seen from above, each as its smallest x and z and its largest x and z.
static func footprints() -> PackedVector4Array:
	var list: PackedVector4Array = []
	for box: AABB in _ROOFED:
		list.append(Vector4(box.position.x, box.position.z, box.end.x, box.end.z))
	return list
