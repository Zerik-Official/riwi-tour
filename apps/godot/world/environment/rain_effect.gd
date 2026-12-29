## Rain that falls around the camera. The streaks are particles that follow the camera, never collide with anything
## and never touch the movement of the visitor; under the roofs of the campus they
## are not drawn. Where they land the drops break, see [RainSplashes]. The number of particles is set once from the render
## tier.
class_name RainEffect
extends Node3D

const _STREAK_SHADER: Shader = preload("res://world/environment/rain_streak.gdshader")
const _SPAWN_HEIGHT: float = 8.0
const _AREA_HALF_SIZE: float = 11.0
const _FALL_SPEED: Vector2 = Vector2(11.0, 13.0)
const _LIFETIME_SECONDS: float = 0.95
const _STREAK_SIZE: Vector2 = Vector2(0.016, 0.6)
const _STREAK_COLOR: Color = Color(0.78, 0.86, 1.0, 0.42)
const _FADE_NEAR: Vector2 = Vector2(0.4, 2.5)
const _EMITTING_THRESHOLD: float = 0.01
const _LOW_TIER_FPS: int = 30
const _STREAKS_PER_SPLASH: int = 10

var _particles: GPUParticles3D
var _splashes: RainSplashes
var _intensity: float = 0.0


func _process(_delta: float) -> void:
	if _particles == null or not _particles.emitting:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		global_position = camera.global_position + Vector3.UP * _SPAWN_HEIGHT


## Creates the particles for a budget of [param particle_count] streaks. [param limited_rate] simulates them at a
## lower frame rate for the lightest tier. A budget of zero or less leaves the rain off.
func configure(particle_count: int, limited_rate: bool) -> void:
	if particle_count <= 0:
		return
	_particles = GPUParticles3D.new()
	_particles.name = "Streaks"
	_particles.amount = particle_count
	_particles.lifetime = _LIFETIME_SECONDS
	_particles.preprocess = _LIFETIME_SECONDS
	_particles.local_coords = false
	_particles.fixed_fps = _LOW_TIER_FPS if limited_rate else 0
	_particles.visibility_aabb = AABB(Vector3(-_AREA_HALF_SIZE, -_SPAWN_HEIGHT - 6.0, -_AREA_HALF_SIZE),
		Vector3(_AREA_HALF_SIZE * 2.0, _SPAWN_HEIGHT + 8.0, _AREA_HALF_SIZE * 2.0))
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_particles.process_material = _process_material()
	_particles.draw_pass_1 = _streak_mesh()
	_particles.emitting = false
	add_child(_particles)
	_splashes = RainSplashes.new(ceili(float(particle_count) / _STREAKS_PER_SPLASH))
	add_child(_splashes)
	set_intensity(_intensity)


## Sets how heavy the rain is, from 0 (none) to 1 (heaviest).
func set_intensity(value: float) -> void:
	var clamped: float = clampf(value, 0.0, 1.0)
	if _particles == null or is_equal_approx(clamped, _intensity) and _particles.emitting == (clamped > _EMITTING_THRESHOLD):
		_intensity = clamped
		return
	_intensity = clamped
	var should_emit: bool = _intensity > _EMITTING_THRESHOLD
	if should_emit and not _particles.emitting:
		var camera: Camera3D = get_viewport().get_camera_3d()
		if camera != null:
			global_position = camera.global_position + Vector3.UP * _SPAWN_HEIGHT
	_particles.amount_ratio = _intensity
	_particles.emitting = should_emit
	_splashes.intensity = _intensity


func _process_material() -> ParticleProcessMaterial:
	var material: ParticleProcessMaterial = ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(_AREA_HALF_SIZE, 0.1, _AREA_HALF_SIZE)
	material.direction = Vector3(0.08, -1.0, 0.04)
	material.spread = 1.0
	material.initial_velocity_min = _FALL_SPEED.x
	material.initial_velocity_max = _FALL_SPEED.y
	material.gravity = Vector3.ZERO
	material.particle_flag_align_y = true
	return material


func _streak_mesh() -> QuadMesh:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _STREAK_SHADER
	material.set_shader_parameter(&"streak_color", _STREAK_COLOR)
	material.set_shader_parameter(&"fade_near", _FADE_NEAR)
	material.set_shader_parameter(&"roofs", CampusArea.footprints())
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = _STREAK_SIZE
	mesh.material = material
	return mesh
