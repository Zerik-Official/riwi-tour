## Box of the streets whose windows reflect their surroundings instead of only the sky.
##
## The reflection probe is captured the first time the box comes on screen, not while the level loads, so a zone the
## visitor never looks at costs nothing. Afterwards it is captured again when the box comes back on screen and at least
## [member refresh_interval] seconds have passed, so the reflections follow the light of the day. While the box is off
## screen the probe is hidden and no mesh samples it.
class_name ReflectionZone
extends Node3D

## Size of the box, in metres, centred on the node. The probe affects the meshes inside it and captures from its centre.
## No side may lie on the ground or on a wall: its pixels would fall in and out of the box and flicker.
@export var size: Vector3 = Vector3(20.0, 12.0, 20.0)
## Shortest time, in seconds, between two captures of the probe.
@export_range(10.0, 3600.0, 1.0, "suffix:s") var refresh_interval: float = 120.0

var _probe: ReflectionProbe
var _captured_at: float = -INF


func _ready() -> void:
	_probe = ReflectionProbe.new()
	_probe.size = size
	_probe.box_projection = true
	_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	_probe.visible = false
	add_child(_probe)
	var notifier: VisibleOnScreenNotifier3D = VisibleOnScreenNotifier3D.new()
	notifier.aabb = AABB(-size * 0.5, size)
	notifier.screen_entered.connect(_on_screen_entered)
	notifier.screen_exited.connect(_on_screen_exited)
	add_child(notifier)


func _on_screen_entered() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _captured_at >= refresh_interval:
		_captured_at = now
		_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	_probe.visible = true


func _on_screen_exited() -> void:
	_probe.visible = false
