## Applies the catalog of displays to the screens and the computers of the scene.
##
## The scene starts with the default content and the catalog swaps it as soon as it arrives. A failure on one screen,
## one download or the whole backend leaves what was already showing. A screen or a computer whose id the catalog does
## not know is reported once and keeps the default.
class_name DisplayDirector
extends Node

## Emitted after a catalog was applied.
signal catalog_applied(catalog: DisplayCatalog)

@export var directory: DisplayDirectory
@export var textures: RemoteTextureLoader
@export var videos: ScreenVideoLoader

var _catalog: DisplayCatalog = null
var _unknown_ids: Dictionary[String, bool] = {}

## Number of screens the scene holds.
var screen_count: int:
	get:
		return get_tree().get_nodes_in_group(DisplayScreen.GROUP).size()


func _ready() -> void:
	directory.catalog_changed.connect(_apply)
	textures.texture_ready.connect(_on_texture_ready)
	textures.texture_failed.connect(
		func(sha256: String, failure: RemoteTextureLoader.Failure) -> void:
			push_warning("[Displays] image %s discarded: %s" % [sha256.left(8), RemoteTextureLoader.failure_name(failure)])
	)
	videos.video_ready.connect(_on_video_ready)
	videos.video_failed.connect(
		func(sha256: String, reason: String) -> void: push_warning("[Displays] video %s discarded: %s" % [sha256.left(8), reason])
	)


## Starts following the catalog served by the backend at [param base_url].
func start(base_url: String) -> void:
	directory.start(base_url)


## Shows what the catalog says on the screens of [param model], a part of the world loaded after the catalog arrived.
func add_model(model: Node3D) -> void:
	if _catalog == null:
		return
	for screen: Node in model.find_children("*", "Node", true, false):
		if screen is DisplayScreen:
			_apply_to_screen(screen as DisplayScreen)


func _apply(catalog: DisplayCatalog) -> void:
	_catalog = catalog
	for node: Node in get_tree().get_nodes_in_group(Computer.GROUP):
		var computer: Computer = node as Computer
		if catalog.computers_on.has(computer.device_id):
			computer.is_on = catalog.computers_on[computer.device_id]
		else:
			_report_unknown(computer.device_id)
	for node: Node in get_tree().get_nodes_in_group(DisplayScreen.GROUP):
		_apply_to_screen(node as DisplayScreen)
	catalog_applied.emit(catalog)


func _apply_to_screen(screen: DisplayScreen) -> void:
	var entry: DisplayEntry = _catalog.screens.get(screen.screen_id)
	if entry == null:
		_report_unknown(screen.screen_id)
		screen.show_default()
		return
	screen.set_on(entry.effective_on)
	if entry.content == null:
		screen.show_default()
	elif entry.content.kind == DisplayContent.Kind.IMAGE:
		textures.request(entry.content.url, entry.content.sha256, entry.content.bytes)
	else:
		videos.request(entry.content.url, entry.content.sha256, entry.content.bytes)


func _on_texture_ready(sha256: String, texture: ImageTexture) -> void:
	for screen: DisplayScreen in _screens_wanting(sha256, DisplayContent.Kind.IMAGE):
		screen.show_image(texture, _catalog.screens[screen.screen_id].content.fit)


func _on_video_ready(sha256: String, path: String) -> void:
	for screen: DisplayScreen in _screens_wanting(sha256, DisplayContent.Kind.VIDEO):
		var content: DisplayContent = _catalog.screens[screen.screen_id].content
		screen.show_video(path, content.fit, content.loops)


func _screens_wanting(sha256: String, kind: DisplayContent.Kind) -> Array[DisplayScreen]:
	var found: Array[DisplayScreen] = []
	if _catalog == null:
		return found
	for node: Node in get_tree().get_nodes_in_group(DisplayScreen.GROUP):
		var screen: DisplayScreen = node as DisplayScreen
		var entry: DisplayEntry = _catalog.screens.get(screen.screen_id)
		if entry != null and entry.content != null and entry.content.kind == kind and entry.content.sha256 == sha256:
			found.append(screen)
	return found


func _report_unknown(id: String) -> void:
	if _unknown_ids.has(id):
		return
	_unknown_ids[id] = true
	push_warning("[Displays] the catalog does not know '%s'; it keeps the default" % id)
