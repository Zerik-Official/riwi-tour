## Board of the reception with the partner companies of RIWI, printed on the wall inside the window of a browser.
##
## The board is self-contained, so it can be moved to any wall without changing code. It starts with the
## default logos shipped in the build and swaps them as soon as [PartnerDirectory] delivers the list; the visitor
## never waits for the backend. The slots are the children of [code]Slots[/code], in the order the partners fill them,
## and each one draws its logo with the shared shader [code]partner_logo.gdshader[/code].
##
## A slot without a partner shows the bare wall. When there are more partners than slots, the wall turns pages every
## [member page_interval] seconds. A logo that cannot be loaded leaves the slot as it was, and the default board is
## shown again when the list is empty.
class_name PartnerWall
extends Node3D

const _LOGO_SHADER: Shader = preload("res://world/partner_wall/partner_logo.gdshader")
const _LIGHT_LOGO: float = 0.86
const _SAMPLE_SIZE: int = 32

## Logos shown until the backend list arrives, or when it is empty, one per slot.
@export var default_logos: Array[Texture2D] = []
## Seconds each page of partners stays visible when there are more partners than slots.
@export_range(5.0, 300.0, 1.0, "suffix:s") var page_interval: float = 20.0
## Seconds between requests of the partner list.
@export_range(60.0, 3600.0, 1.0, "suffix:s") var refresh_interval: float = 300.0

var _slot_materials: Array[ShaderMaterial] = []
var _partners: Array[PartnerLogo] = []
var _textures: Dictionary[String, ImageTexture] = {}
var _rejected: Dictionary[String, bool] = {}
var _page: int = 0

@onready var _slots: Node3D = $Slots
@onready var _directory: PartnerDirectory = $PartnerDirectory
@onready var _loader: RemoteTextureLoader = $RemoteTextureLoader
@onready var _page_timer: Timer = $PageTimer

## Number of slots of the wall.
var slot_count: int:
	get:
		return _slot_materials.size()

## Revision of the partner list in use, or [code]-1[/code] while only the default wall is shown.
var revision: int:
	get:
		return _directory.revision

## Outcome of the last attempt to refresh the partner list.
var refresh_state: PartnerDirectory.RefreshState:
	get:
		return _directory.state

## Unix time at which the last refresh attempt ended, or zero when none has.
var last_refresh_unix: float:
	get:
		return _directory.last_refresh_unix

## Extra detail of the last refresh attempt, such as the HTTP status of a failure.
var refresh_detail: String:
	get:
		return _directory.last_detail

## Number of partners of the visible page whose logo is loaded.
var loaded_logo_count: int:
	get:
		return _partners_on_page(_page).filter(func(partner: PartnerLogo) -> bool: return _textures.has(partner.sha256)).size()

## Number of partners of the visible page.
var page_logo_count: int:
	get:
		return _partners_on_page(_page).size()

## Visible page, counted from zero.
var page: int:
	get:
		return _page

## Number of pages the partner list needs.
var page_count: int:
	get:
		return maxi(1, ceili(float(_partners.size()) / float(maxi(1, slot_count))))


func _ready() -> void:
	for child: Node in _slots.get_children():
		if child is MeshInstance3D:
			_register_slot(child as MeshInstance3D)
	_directory.partners_changed.connect(_on_partners_changed)
	_directory.refresh_finished.connect(_request_visible_logos)
	_loader.texture_ready.connect(_on_texture_ready)
	_loader.texture_failed.connect(_on_texture_failed)
	_page_timer.timeout.connect(_turn_page)
	_show_default_wall()


## Starts fetching the partner list from the backend configured for the experience, sizing the textures for
## [param quality]. Without a backend URL only the default board is shown.
func start(quality: RenderQuality) -> void:
	_loader.max_texture_dimension = quality.texture_max_size()
	_directory.refresh_interval = refresh_interval
	var base_url: String = BackendRestUrl.from_websocket_url(EnvironmentConfig.resolve_backend_url())
	print("[Partners] %s" % ("requesting %s" % base_url if not base_url.is_empty() else "no backend url configured, default wall only"))
	_directory.start(base_url)


func _register_slot(slot: MeshInstance3D) -> void:
	var quad: QuadMesh = slot.mesh as QuadMesh
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _LOGO_SHADER
	material.set_shader_parameter(&"slot_aspect", quad.size.x / quad.size.y)
	slot.material_override = material
	_slot_materials.append(material)


func _on_partners_changed(new_revision: int, new_partners: Array[PartnerLogo]) -> void:
	print("[Partners] revision %d with %d partners" % [new_revision, new_partners.size()])
	_partners = new_partners
	var listed: Array[String] = []
	for partner: PartnerLogo in _partners:
		listed.append(partner.sha256)
	for sha: String in _rejected.keys():
		if not listed.has(sha):
			_rejected.erase(sha)
	_loader.prune_cache(listed)
	_page = clampi(_page, 0, page_count - 1)
	if _partners.is_empty():
		_textures.clear()
		_show_default_wall()
	else:
		_request_visible_logos()
		_apply_page()
	_update_rotation()


func _on_texture_ready(sha256: String, texture: ImageTexture) -> void:
	if not _wanted_shas().has(sha256):
		return
	_textures[sha256] = texture
	_apply_page()


func _on_texture_failed(sha256: String, failure: RemoteTextureLoader.Failure) -> void:
	print("[Partners] logo %s discarded: %s" % [sha256.left(8), RemoteTextureLoader.failure_name(failure)])
	if RemoteTextureLoader.is_permanent(failure):
		_rejected[sha256] = true


func _turn_page() -> void:
	_page = (_page + 1) % page_count
	_request_visible_logos()
	_apply_page()


func _update_rotation() -> void:
	if page_count > 1:
		if _page_timer.is_stopped():
			_page_timer.start(page_interval)
	else:
		_page_timer.stop()


func _request_visible_logos() -> void:
	var pages: Array[int] = [_page, (_page + 1) % page_count]
	for page_index: int in pages:
		for partner: PartnerLogo in _partners_on_page(page_index):
			if _textures.has(partner.sha256) or _rejected.has(partner.sha256) or _loader.is_pending(partner.sha256):
				continue
			_loader.request(partner.url, partner.sha256, partner.bytes)
	var wanted: Array[String] = _wanted_shas()
	for sha: String in _textures.keys():
		if not wanted.has(sha):
			_textures.erase(sha)


func _wanted_shas() -> Array[String]:
	var wanted: Array[String] = []
	for page_index: int in [_page, (_page + 1) % page_count]:
		for partner: PartnerLogo in _partners_on_page(page_index):
			wanted.append(partner.sha256)
	return wanted


func _partners_on_page(page_index: int) -> Array[PartnerLogo]:
	var start: int = page_index * slot_count
	if start >= _partners.size():
		return []
	return _partners.slice(start, mini(start + slot_count, _partners.size()))


func _apply_page() -> void:
	var on_page: Array[PartnerLogo] = _partners_on_page(_page)
	for index: int in slot_count:
		if index >= on_page.size():
			_show(index, null)
		elif _textures.has(on_page[index].sha256):
			_show(index, _textures[on_page[index].sha256])


func _show_default_wall() -> void:
	for index: int in slot_count:
		_show(index, default_logos[index] if index < default_logos.size() else null)


func _show(slot_index: int, texture: Texture2D) -> void:
	var material: ShaderMaterial = _slot_materials[slot_index]
	material.set_shader_parameter(&"logo", texture)
	material.set_shader_parameter(&"has_logo", texture != null)
	if texture != null:
		material.set_shader_parameter(&"logo_aspect", float(texture.get_width()) / float(texture.get_height()))
		material.set_shader_parameter(&"is_light", is_light_logo(texture.get_image()))


## Whether [param image] is a white logo on a transparent background, which would not be seen on a white wall.
static func is_light_logo(image: Image) -> bool:
	if image == null or image.is_empty():
		return false
	var sample: Image = image.duplicate() as Image
	if sample.is_compressed() and sample.decompress() != OK:
		return false
	sample.convert(Image.FORMAT_RGBA8)
	sample.resize(_SAMPLE_SIZE, _SAMPLE_SIZE, Image.INTERPOLATE_BILINEAR)
	var covered: float = 0.0
	var light: float = 0.0
	for y: int in _SAMPLE_SIZE:
		for x: int in _SAMPLE_SIZE:
			var pixel: Color = sample.get_pixel(x, y)
			covered += pixel.a
			light += pixel.a * minf(pixel.r, minf(pixel.g, pixel.b))
	var area: float = float(_SAMPLE_SIZE * _SAMPLE_SIZE)
	return covered > 0.0 and covered < area * 0.95 and light / covered > _LIGHT_LOGO
