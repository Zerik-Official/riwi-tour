## First-person visitor that walks through the experience with gravity and collisions.
## Reads the [code]move_*[/code] and [code]jump[/code] actions, which are fed by keyboard, gamepad or the touch controls.
class_name Visitor
extends CharacterBody3D

@export var settings: VisitorMovementSettings

@onready var _look: VisitorLook = $VisitorLook
@onready var _head: Node3D = $Head

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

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


func _physics_process(delta: float) -> void:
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


func _read_move_direction() -> Vector3:
	var input: Vector2 = Vector2(
		Input.get_axis(&"move_left", &"move_right"),
		Input.get_axis(&"move_forward", &"move_back")
	).limit_length(1.0)
	return transform.basis * Vector3(input.x, 0.0, input.y)
