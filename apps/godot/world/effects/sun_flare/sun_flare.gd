## Glare drawn over the screen while the visitor looks towards the sun: a blinding centre with fine uneven rays and a
## faint halo, and some soft reflections mirrored through the middle of the screen. It fades out when a building,
## the visitor or the horizon hides the sun, little by little as the edge of the building crosses it.
class_name SunFlare
extends CanvasLayer

## Light whose direction places the sun on the screen.
@export var sun: DirectionalLight3D
## Overall strength of the flare.
@export_range(0.0, 2.0, 0.01) var intensity: float = 1.0
## How fast the flare appears and disappears, in full fades per second.
@export_range(0.5, 20.0, 0.1) var fade_speed: float = 6.0
## Distance of the ray that checks whether something stands between the camera and the sun.
@export_range(10.0, 2000.0, 1.0, "suffix:m") var occlusion_distance: float = 600.0
## Physics layers that hide the sun.
@export_flags_3d_physics var occlusion_mask: int = 1

const _SCREEN_MARGIN: float = 0.15
const _HORIZON_FADE: float = 0.12
## How much of the colour of the light is lost in the glare.
const _WHITENING: float = 0.35
## Points of the sun and of its glow that are looked at, in radians away from its middle.
const _SAMPLES: Array[Vector2] = [
	Vector2.ZERO, Vector2(0.02, 0.0), Vector2(-0.02, 0.0), Vector2(0.0, 0.02), Vector2(0.0, -0.02),
]

var _visibility: float = 0.0
var _exposure: float = 0.0

@onready var _overlay: ColorRect = $Overlay
@onready var _material: ShaderMaterial = _overlay.material as ShaderMaterial


func _ready() -> void:
	_overlay.visible = false


func _physics_process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or sun == null:
		_exposure = 0.0
		return
	var origin: Vector3 = camera.global_position
	var space: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	var basis: Basis = sun.global_transform.basis.orthonormalized()
	var bodies: Array[RID] = _bodies_holding(camera)
	var free: int = 0
	for sample: Vector2 in _SAMPLES:
		var target: Vector3 = origin + (basis * Vector3(sample.x, sample.y, 1.0)).normalized() * occlusion_distance
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, target, occlusion_mask, bodies)).is_empty():
			free += 1
		elif sample == Vector2.ZERO:
			free = 0
			break
	_exposure = float(free) / _SAMPLES.size()


func _process(delta: float) -> void:
	_visibility = move_toward(_visibility, _target_visibility(), fade_speed * delta)
	_overlay.visible = _visibility > 0.001
	if _overlay.visible:
		_material.set_shader_parameter("visibility", _visibility * intensity)


func _target_visibility() -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or sun == null or not sun.visible or sun.light_energy <= 0.0 or _exposure <= 0.0:
		return 0.0
	var to_sun: Vector3 = _sun_direction()
	var far_point: Vector3 = camera.global_position + to_sun * occlusion_distance
	if to_sun.y <= 0.0 or camera.is_position_behind(far_point):
		return 0.0
	var size: Vector2 = get_viewport().get_visible_rect().size
	var uv: Vector2 = camera.unproject_position(far_point) / size
	_material.set_shader_parameter("sun_position", uv)
	_material.set_shader_parameter("aspect", size.x / size.y)
	_material.set_shader_parameter("sun_color", _tint())
	var outside: float = maxf(maxf(-uv.x, uv.x - 1.0), maxf(-uv.y, uv.y - 1.0))
	var on_screen: float = 1.0 - clampf(outside / _SCREEN_MARGIN, 0.0, 1.0)
	return _exposure * on_screen * smoothstep(0.0, _HORIZON_FADE, to_sun.y)


func _sun_direction() -> Vector3:
	return sun.global_transform.basis.z.normalized()


func _tint() -> Vector3:
	var color: Color = sun.light_color.lerp(Color.WHITE, _WHITENING)
	return Vector3(color.r, color.g, color.b) / maxf(maxf(color.r, color.g), maxf(color.b, 0.001))


func _bodies_holding(camera: Camera3D) -> Array[RID]:
	var bodies: Array[RID] = []
	var node: Node = camera
	while node != null:
		if node is CollisionObject3D:
			bodies.append((node as CollisionObject3D).get_rid())
		node = node.get_parent()
	return bodies
