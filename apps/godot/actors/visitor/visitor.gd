## First-person visitor that walks through the experience with gravity and collisions.
## Reads the [code]move_*[/code] and [code]jump[/code] actions, which are fed by keyboard, gamepad or the touch controls.
##
## While [member is_flying] the visitor moves towards where the camera looks, through everything, goes up with
## [code]jump[/code] and down with Shift.
class_name Visitor
extends CharacterBody3D

@export var settings: VisitorMovementSettings

const _LOWEST_FLIGHT: float = 0.2

@onready var _look: VisitorLook = $VisitorLook
@onready var _head: Node3D = $Head

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _solid_mask: int = 0

## Whether the visitor flies, free from the gravity and the walls. When it ends the visitor falls to the ground.
var is_flying: bool = false:
	set(value):
		if value == is_flying:
			return
		is_flying = value
		velocity = Vector3.ZERO
		if value:
			_solid_mask = collision_mask
		collision_mask = 0 if value else _solid_mask
		motion_mode = MOTION_MODE_FLOATING if value else MOTION_MODE_GROUNDED

## Speed of the flight, in metres per second.
var fly_speed: float = 12.0

## Camera of the visitor's eyes.
var camera: Camera3D:
	get:
		return _head.get_node("Camera3D")

## When [code]false[/code] the visitor neither walks, jumps nor looks around, as while using a computer.
var controls_enabled: bool = true:
	set(value):
		controls_enabled = value
		if _look != null:
			_look.is_enabled = value

## Up/down look angle of the camera in radians; positive looks up.
var camera_pitch: float:
	get:
		return _head.rotation.x


func _ready() -> void:
	_look.setup(self, _head, settings)
	fly_speed = settings.fly_speed
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()


func _physics_process(delta: float) -> void:
	if is_flying:
		_fly(delta)
		return
	if not is_on_floor():
		velocity.y -= _gravity * settings.gravity_scale * delta
	elif controls_enabled and Input.is_action_just_pressed(&"jump"):
		velocity.y = settings.jump_velocity
	var target: Vector3 = _read_move_direction() * settings.walk_speed if controls_enabled else Vector3.ZERO
	var rate: float = settings.acceleration if target != Vector3.ZERO else settings.deceleration
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(target, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()


## Teleports the visitor to [param target] looking along [param yaw] and [param pitch] radians, and stops any movement.
## The pitch is clamped to the limit of the movement settings.
func place_at(target: Vector3, yaw: float, pitch: float) -> void:
	global_position = target
	rotation.y = yaw
	var max_pitch: float = deg_to_rad(settings.max_pitch_degrees)
	_head.rotation.x = clampf(pitch, -max_pitch, max_pitch)
	velocity = Vector3.ZERO


## Forwards a touch drag in screen pixels to the camera look.
func apply_touch_look(drag: Vector2) -> void:
	if controls_enabled:
		_look.apply_touch_drag(drag)


func _fit_view() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	camera.fov = settings.upright_field_of_view if size.y > size.x else settings.field_of_view


func _fly(delta: float) -> void:
	var target: Vector3 = _read_flight_direction() * fly_speed if controls_enabled else Vector3.ZERO
	velocity = velocity.move_toward(target, fly_speed * delta / settings.fly_smoothing)
	move_and_slide()
	global_position.y = maxf(global_position.y, _LOWEST_FLIGHT)


func _read_flight_direction() -> Vector3:
	var input: Vector2 = _read_move_input()
	var rise: float = Input.get_action_strength(&"jump") - float(Input.is_physical_key_pressed(KEY_SHIFT))
	return (transform.basis * _head.basis * Vector3(input.x, 0.0, input.y) + Vector3.UP * rise).limit_length(1.0)


func _read_move_direction() -> Vector3:
	var input: Vector2 = _read_move_input()
	return transform.basis * Vector3(input.x, 0.0, input.y)


func _read_move_input() -> Vector2:
	return Vector2(
		Input.get_axis(&"move_left", &"move_right"),
		Input.get_axis(&"move_forward", &"move_back")
	).limit_length(1.0)
