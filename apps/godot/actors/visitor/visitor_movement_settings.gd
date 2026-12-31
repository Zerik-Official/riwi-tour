@tool
## Tunable movement and look parameters for the first-person visitor.
class_name VisitorMovementSettings
extends Resource

@export_range(0.5, 10.0, 0.1, "suffix:m/s") var walk_speed: float = 3.5
@export_range(1.0, 60.0, 0.5, "suffix:m/s²") var acceleration: float = 18.0
@export_range(1.0, 60.0, 0.5, "suffix:m/s²") var deceleration: float = 22.0
@export_range(0.0, 3.0, 0.05) var gravity_scale: float = 1.0
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var jump_velocity: float = 4.5
## Speed at the start of a flight.
@export_range(1.0, 60.0, 0.5, "suffix:m/s") var fly_speed: float = 12.0
## Seconds a flight takes to reach its speed or to stop.
@export_range(0.05, 2.0, 0.05, "suffix:s") var fly_smoothing: float = 0.25
## Vertical field of view of the eyes.
@export_range(30.0, 100.0, 1.0, "suffix:°") var field_of_view: float = 58.0
## Vertical field of view on an upright screen, which is much narrower than tall.
@export_range(30.0, 100.0, 1.0, "suffix:°") var upright_field_of_view: float = 72.0
## Radians of rotation per pixel of mouse motion.
@export_range(0.0005, 0.01, 0.0001) var mouse_sensitivity: float = 0.0025
## Radians of rotation per pixel of touch drag.
@export_range(0.001, 0.02, 0.0005) var touch_sensitivity: float = 0.005
@export_range(10.0, 89.0, 1.0, "suffix:°") var max_pitch_degrees: float = 80.0
