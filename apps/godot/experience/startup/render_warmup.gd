## Prepares the graphics of the world behind a loading screen. A Vulkan driver compiles a pipeline for each kind of
## material the first time it is drawn, and on some phones each one takes seconds, so drawing the whole world at once
## would freeze the first frame for minutes. This draws one kind per frame, shows the progress and records how long the
## slow ones took. The game is silent meanwhile. It hides the instances only in the renderer, so the nodes keep their own visibility.
class_name RenderWarmup
extends CanvasLayer

## Emitted when every kind of material has been drawn and the world is visible.
signal finished

const _SCENE_PATH: String = "res://experience/startup/render_warmup.tscn"
## Frames drawn without the world before the first step, so the screen is visible while the driver works.
const _FRAMES_BEFORE: int = 2
## Where the bar of the [Lobby] stopped, so this one goes on from there.
const _FIRST_PROGRESS: float = 0.4
const _SLOW_STEP_MSEC: int = 1000
const _LOGGED_STEPS: int = 12
## Box that keeps the instance of a step in front of the camera wherever it is.
const _EVERYWHERE: AABB = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)

const _MASTER_BUS: int = 0

var _instances: Array[GeometryInstance3D] = []

@onready var _title: Label = %Title
@onready var _label: Label = %Label
@onready var _progress: ProgressBar = %Progress


func _exit_tree() -> void:
	AudioServer.set_bus_mute(_MASTER_BUS, false)


## Returns whether the renderer compiles pipelines, which the Compatibility one does not.
static func is_needed() -> bool:
	return RenderingServer.get_rendering_device() != null


## Creates the loading screen.
static func create() -> RenderWarmup:
	return (load(_SCENE_PATH) as PackedScene).instantiate()


## Draws the visible meshes under [param world], kind by kind. It has to be inside the tree.
func run(world: Node3D) -> void:
	AudioServer.set_bus_mute(_MASTER_BUS, true)
	UiTranslations.ensure_registered()
	_title.text = tr(&"lobby.title")
	_label.text = tr(&"lobby.building")
	_progress.value = _FIRST_PROGRESS
	var samples: Array[GeometryInstance3D] = _hide_world(world)
	for frame: int in _FRAMES_BEFORE:
		await RenderingServer.frame_post_draw
	var started: int = Time.get_ticks_msec()
	var slow: PackedStringArray = []
	for step: int in samples.size():
		var sample: GeometryInstance3D = samples[step]
		if is_instance_valid(sample):
			var step_started: int = Time.get_ticks_msec()
			_show_everywhere(sample)
			await RenderingServer.frame_post_draw
			var elapsed: int = Time.get_ticks_msec() - step_started
			if elapsed > _SLOW_STEP_MSEC:
				slow.append("%s %d ms" % [sample.name, elapsed])
				if slow.size() <= _LOGGED_STEPS:
					print("[Warmup] %d/%d %s" % [step + 1, samples.size(), slow[-1]])
			if is_instance_valid(sample):
				_restore(sample)
		_progress.value = lerpf(_FIRST_PROGRESS, 1.0, float(step + 1) / samples.size())
	for instance: Variant in _instances:
		if is_instance_valid(instance):
			_restore(instance)
	print("[Warmup] %d kinds in %d ms, %d slow" % [samples.size(), Time.get_ticks_msec() - started, slow.size()])
	await RenderingServer.frame_post_draw
	finished.emit()
	queue_free()


## Returns a text that is the same for two materials drawn by the same shader: the options that change its code and the
## textures it has, but not their values.
static func kind_of(material: Material) -> String:
	if material == null:
		return ""
	if material is ShaderMaterial:
		return str((material as ShaderMaterial).shader.get_rid())
	var options: PackedStringArray = []
	for property: Dictionary in material.get_property_list():
		if not property["usage"] & PROPERTY_USAGE_STORAGE:
			continue
		var value: Variant = material.get(property["name"])
		if value is bool or value is int:
			options.append("%s=%s" % [property["name"], value])
		elif value is Texture2D:
			options.append(property["name"])
	return ",".join(options)


func _hide_world(world: Node3D) -> Array[GeometryInstance3D]:
	var kinds: Dictionary[String, bool] = {}
	var known: Dictionary[Material, String] = {}
	var samples: Array[GeometryInstance3D] = []
	for node: Node in world.find_children("*", "GeometryInstance3D", true, false):
		var instance: GeometryInstance3D = node
		if not instance.is_visible_in_tree():
			continue
		_instances.append(instance)
		RenderingServer.instance_set_visible(instance.get_instance(), false)
		var is_new: bool = false
		for kind: String in _kinds_in(instance, known):
			if not kinds.has(kind):
				kinds[kind] = true
				is_new = true
		if is_new:
			samples.append(instance)
	return samples


func _kinds_in(instance: GeometryInstance3D, known: Dictionary[Material, String]) -> PackedStringArray:
	var mesh: Mesh = null
	if instance is MeshInstance3D:
		mesh = (instance as MeshInstance3D).mesh
	elif instance is MultiMeshInstance3D and (instance as MultiMeshInstance3D).multimesh != null:
		mesh = (instance as MultiMeshInstance3D).multimesh.mesh
	if mesh == null:
		return [str(instance.get_instance_id())]
	var kinds: PackedStringArray = []
	for surface: int in mesh.get_surface_count():
		var material: Material = instance.material_override
		if instance is MeshInstance3D:
			material = (instance as MeshInstance3D).get_active_material(surface)
		elif material == null:
			material = mesh.surface_get_material(surface)
		if not known.has(material):
			known[material] = kind_of(material)
		var format: int = 0
		if mesh is ArrayMesh:
			format = (mesh as ArrayMesh).surface_get_format(surface)
		kinds.append("%s|%d|%s" % [instance.get_class(), format, known[material]])
	return kinds


func _show_everywhere(instance: GeometryInstance3D) -> void:
	var rid: RID = instance.get_instance()
	RenderingServer.instance_set_custom_aabb(rid, _EVERYWHERE)
	RenderingServer.instance_geometry_set_visibility_range(
		rid, 0.0, 0.0, 0.0, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED
	)
	RenderingServer.instance_set_visible(rid, true)


func _restore(instance: GeometryInstance3D) -> void:
	var rid: RID = instance.get_instance()
	RenderingServer.instance_set_custom_aabb(rid, instance.custom_aabb)
	RenderingServer.instance_geometry_set_visibility_range(
		rid, instance.visibility_range_begin, instance.visibility_range_end, instance.visibility_range_begin_margin,
		instance.visibility_range_end_margin, int(instance.visibility_range_fade_mode)
	)
	RenderingServer.instance_set_visible(rid, instance.is_visible_in_tree())
