## Streets around the RIWI campus, exported from Blender as one mesh per quadrant of the crossing of Calle 40 and
## Carrera 50 and the street furniture as square chunks named [code]Props_<x>_<y>[/code]. The trees are
## planted on the marks of the models, see [StreetTrees].
##
## The core around the campus is always loaded. The east district, with the Aduana, and the ground floor of the campus
## come in models of their own, the [member regions], that load in the background as the camera nears them and are
## freed when it moves away. The campus is the exception at the start: [method start] waits for it, because the visit begins
## at its door and without its rooms the street behind would be seen through the glass.
##
## Godot already skips every mesh outside the camera. On top of that, [method start] hides the furniture chunks farther
## than the distance of the quality tier, removes the [ReflectionZone] children on the tiers without local
## reflections and sets the tree crowns swaying, see [FoliageWind]. Each region gets the same once it loads, and loses
## the probes that light its rooms on those tiers. Under the roof of the campus only the nearest stretch of street can be
## seen, through the doors, so the rest of the furniture, the trees and the east district are not drawn.
class_name ExteriorLevel
extends Node3D

## Emitted when a model has been dressed: the core once and each region every time it loads.
signal model_added(model: Node3D)
## Emitted when the visitor goes into the ground floor of the campus, from which the streets are out of view, or leaves it.
signal indoors_changed(is_inside: bool)
## Emitted when the visitor comes under the roof of the campus, on any floor, or leaves it.
signal roof_changed(is_roofed: bool)

const _PROPS_PREFIX: String = "Props_"
const _RANGE_MARGIN: float = 10.0
const _CHECK_INTERVAL: float = 0.5
const _INDOOR_DRAW_DISTANCE: float = 42.0

## Parts of the exterior loaded and freed by distance.
@export var regions: Array[ExteriorRegion] = []

var _quality: RenderQuality
var _loaded: Dictionary[ExteriorRegion, Node3D] = {}
var _loading: Array[ExteriorRegion] = []
var _until_check: float = 0.0
var _is_indoors: bool = false
var _is_roofed: bool = false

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
	_set_indoors(CampusArea.is_enclosed(camera.global_position))
	_set_roofed(CampusArea.is_roofed(camera.global_position))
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
	for region: ExteriorRegion in regions:
		if region.is_campus:
			_add_region(region, load(region.scene_path))
	set_process(true)


func _dress(model: Node3D) -> void:
	FoliageWind.apply(model)
	StreetTrees.plant(model, _quality.leaves_draw_distance())
	if _quality.ground_detail():
		GroundDetail.apply(model)
	_limit_view(model)
	model_added.emit(model)


func _set_indoors(is_inside: bool) -> void:
	if is_inside == _is_indoors:
		return
	_is_indoors = is_inside
	_limit_view(_model)
	for region: ExteriorRegion in _loaded:
		_limit_view(_loaded[region])
		_loaded[region].visible = not is_inside or region.is_campus
	indoors_changed.emit(is_inside)


func _set_roofed(is_roofed: bool) -> void:
	if is_roofed == _is_roofed:
		return
	_is_roofed = is_roofed
	roof_changed.emit(is_roofed)


func _limit_view(model: Node3D) -> void:
	var props_distance: float = _INDOOR_DRAW_DISTANCE if _is_indoors else _quality.props_draw_distance()
	DrawDistance.apply(model, props_distance, _RANGE_MARGIN, _PROPS_PREFIX + "*")
	StreetTrees.limit(model, _INDOOR_DRAW_DISTANCE if _is_indoors else 0.0)


func _poll(region: ExteriorRegion) -> void:
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(region.scene_path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	_loading.erase(region)
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		push_warning("[Exterior] could not load region %s" % region.scene_path)
		return
	_add_region(region, ResourceLoader.load_threaded_get(region.scene_path))


func _add_region(region: ExteriorRegion, scene: PackedScene) -> void:
	var model: Node3D = scene.instantiate()
	add_child(model)
	_dress(model)
	if not _quality.local_reflections():
		for probe: Node in model.find_children("*", "ReflectionProbe", true, false):
			probe.queue_free()
	_loaded[region] = model
	model.visible = not _is_indoors or region.is_campus
