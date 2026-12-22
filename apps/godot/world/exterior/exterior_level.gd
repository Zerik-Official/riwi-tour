## Streets around the RIWI campus, exported from Blender as one mesh per quadrant of the crossing of Calle 40 and
## Carrera 50 and the street furniture as square chunks named [code]Props_<x>_<y>[/code].
##
## The core around the campus is always loaded. The east district, with the Aduana, and the ground floor of the campus
## come in models of their own, the [member regions], that load in the background as the camera nears them and are
## freed when it moves away.
##
## Godot already skips every mesh outside the camera. On top of that, [method start] hides the furniture chunks farther
## than the distance of the quality tier, removes the [ReflectionZone] children on the tiers without local
## reflections and sets the tree crowns swaying, see [FoliageWind]. Each region gets the same once it loads.
class_name ExteriorLevel
extends Node3D

const _PROPS_PREFIX: String = "Props_"
const _RANGE_MARGIN: float = 10.0
const _CHECK_INTERVAL: float = 0.5

## Parts of the exterior loaded and freed by distance.
@export var regions: Array[ExteriorRegion] = []

var _quality: RenderQuality
var _loaded: Dictionary[ExteriorRegion, Node3D] = {}
var _loading: Array[ExteriorRegion] = []
var _until_check: float = 0.0

@onready var _model: Node3D = $RiwiExterior


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	for region: ExteriorRegion in _loading.duplicate():
		_poll(region)
	_until_check -= delta
	if _until_check > 0.0:
		return
	_until_check = _CHECK_INTERVAL
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var point: Vector3 = to_local(camera.global_position)
	for region: ExteriorRegion in regions:
		var distance: float = region.distance_to(point)
		if distance < region.load_distance and not _loaded.has(region) and not _loading.has(region):
			ResourceLoader.load_threaded_request(region.scene_path, "PackedScene", true)
			_loading.append(region)
		elif distance > region.unload_distance and _loaded.has(region):
			_loaded[region].queue_free()
			_loaded.erase(region)


## Applies the draw distance of the furniture and the reflections allowed by [param quality], and the wind, and starts
## loading the regions near the camera.
func start(quality: RenderQuality) -> void:
	_quality = quality
	_dress(_model)
	if not quality.local_reflections():
		for child: Node in get_children():
			if child is ReflectionZone:
				child.queue_free()
	set_process(true)


func _dress(model: Node3D) -> void:
	DrawDistance.apply(model, _quality.props_draw_distance(), _RANGE_MARGIN, _PROPS_PREFIX + "*")
	FoliageWind.apply(model)


func _poll(region: ExteriorRegion) -> void:
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(region.scene_path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	_loading.erase(region)
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		push_warning("[Exterior] could not load region %s" % region.scene_path)
		return
	var scene: PackedScene = ResourceLoader.load_threaded_get(region.scene_path)
	var model: Node3D = scene.instantiate()
	add_child(model)
	_dress(model)
	_loaded[region] = model
