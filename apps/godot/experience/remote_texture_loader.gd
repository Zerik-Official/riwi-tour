## Downloads images, keeps them in [code]user://[/code] keyed by their SHA-256 and turns them into textures.
##
## It is the one place that fetches remote images for the experience: the partner wall and the in-game screens share it.
## Callers identify an image by the [code]sha256[/code] the backend declares for it. A file whose content does not hash
## to that value is rejected, a file already in the cache is never downloaded again and the cache keeps working offline.
## Every image is handled on its own: a failure is reported through [signal texture_failed] and never affects the
## rest of the queue.
##
## Only an image that decodes successfully is written to the cache. Images are limited in weight and in pixels,
## decoded one per frame, shrunk to [member max_texture_dimension] and given mipmaps. The loader does not keep the
## textures it produces; whoever receives them owns them.
class_name RemoteTextureLoader
extends Node

## Why an image could not be turned into a texture.
enum Failure {
	## The request did not complete: no connection, a timeout or a canceled transfer.
	NETWORK,
	## The server answered with a status other than 200.
	HTTP_STATUS,
	## The file is heavier than [member max_download_bytes].
	TOO_LARGE,
	## The downloaded bytes do not hash to the declared SHA-256.
	HASH_MISMATCH,
	## The file is not a PNG, JPEG or WebP image.
	UNSUPPORTED_FORMAT,
	## The file claims to be an image but cannot be decoded.
	CORRUPT,
	## The image is larger than [member max_source_dimension] pixels on one side.
	TOO_MANY_PIXELS,
}

## Emitted when the image identified by [param sha256] is ready to be used as [param texture].
signal texture_ready(sha256: String, texture: ImageTexture)
## Emitted when the image identified by [param sha256] was discarded. See [method is_permanent].
signal texture_failed(sha256: String, failure: Failure)

const _CACHE_EXTENSION: String = ".img"
const _TEMPORARY_EXTENSION: String = ".tmp"
const _SHA256_LENGTH: int = 64

## Folder in [code]user://[/code] where the downloaded files are kept. Use a different folder for each consumer so
## that [method prune_cache] never removes files that belong to another one.
@export var cache_directory: String = "user://remote_textures"
## Heaviest file that is downloaded or read from the cache.
@export_range(1024, 16777216, 1024, "suffix:B") var max_download_bytes: int = 1048576
## Largest side, in pixels, that a file may declare. Bigger images are discarded without being decoded.
@export_range(16, 16384, 1, "suffix:px") var max_source_dimension: int = 4096
## Longest side of the produced textures. Larger images are scaled down keeping their aspect ratio.
@export_range(16, 4096, 1, "suffix:px") var max_texture_dimension: int = 1024
## Number of downloads running at the same time.
@export_range(1, 8) var max_parallel_downloads: int = 2
## Seconds before a stalled download is given up.
@export_range(1.0, 120.0, 1.0, "suffix:s") var download_timeout: float = 20.0

var _queue: Array[Dictionary] = []
var _in_flight: Dictionary[String, bool] = {}
var _active_downloads: int = 0
var _decoding: bool = false


## Returns [code]true[/code] when retrying later cannot succeed because the file itself is wrong. A transient failure,
## such as a lost connection, returns [code]false[/code].
static func is_permanent(failure: Failure) -> bool:
	return failure != Failure.NETWORK and failure != Failure.HTTP_STATUS


## Returns a short English name of [param failure] for logs.
static func failure_name(failure: Failure) -> String:
	return str(Failure.find_key(failure)).to_lower()


## Queues the image at [param url] whose SHA-256 is [param sha256]. It is read from the cache when it is there and
## downloaded otherwise; the outcome arrives through [signal texture_ready] or [signal texture_failed].
## [param declared_bytes] is the size announced by the backend, used to refuse a heavy file before downloading it.
## Requesting an image that is already queued or running does nothing.
func request(url: String, sha256: String, declared_bytes: int = 0) -> void:
	var key: String = sha256.to_lower()
	if _in_flight.has(key):
		return
	_in_flight[key] = true
	_queue.append({"url": url, "sha256": key, "declared_bytes": declared_bytes})
	_pump()


## Returns [code]true[/code] while the image identified by [param sha256] is queued, downloading or being decoded.
func is_pending(sha256: String) -> bool:
	return _in_flight.has(sha256.to_lower())


## Deletes every cached file whose SHA-256 is not in [param keep] and returns how many were removed.
func prune_cache(keep: Array[String]) -> int:
	var directory: DirAccess = DirAccess.open(cache_directory)
	if directory == null:
		return 0
	var removed: int = 0
	for file_name: String in directory.get_files():
		if file_name.ends_with(_CACHE_EXTENSION) and keep.has(file_name.get_basename()):
			continue
		if directory.remove(file_name) == OK:
			removed += 1
	return removed


func _pump() -> void:
	while _active_downloads < max_parallel_downloads and not _queue.is_empty():
		var job: Dictionary = _queue.pop_front()
		_active_downloads += 1
		_run(job)


func _run(job: Dictionary) -> void:
	var sha256: String = job["sha256"]
	var bytes: PackedByteArray = _read_cached(sha256)
	var was_cached: bool = not bytes.is_empty()
	if not was_cached:
		bytes = await _download(job)
	_active_downloads -= 1
	if not bytes.is_empty():
		await _decode(sha256, bytes, was_cached)
	_in_flight.erase(sha256)
	_pump()


func _download(job: Dictionary) -> PackedByteArray:
	var sha256: String = job["sha256"]
	if int(job["declared_bytes"]) > max_download_bytes:
		_fail(sha256, Failure.TOO_LARGE)
		return PackedByteArray()
	var request_node: HTTPRequest = HTTPRequest.new()
	request_node.body_size_limit = max_download_bytes
	request_node.timeout = download_timeout
	add_child(request_node)
	if request_node.request(str(job["url"])) != OK:
		request_node.queue_free()
		_fail(sha256, Failure.NETWORK)
		return PackedByteArray()
	var response: Array = await request_node.request_completed
	request_node.queue_free()
	var result: int = response[0]
	var status: int = response[1]
	var body: PackedByteArray = response[3]
	if result == HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
		_fail(sha256, Failure.TOO_LARGE)
		return PackedByteArray()
	if result != HTTPRequest.RESULT_SUCCESS:
		_fail(sha256, Failure.NETWORK)
		return PackedByteArray()
	if status != HTTPClient.RESPONSE_OK:
		_fail(sha256, Failure.HTTP_STATUS)
		return PackedByteArray()
	if body.size() > max_download_bytes:
		_fail(sha256, Failure.TOO_LARGE)
		return PackedByteArray()
	if _hash(body) != sha256:
		_fail(sha256, Failure.HASH_MISMATCH)
		return PackedByteArray()
	return body


func _decode(sha256: String, bytes: PackedByteArray, was_cached: bool) -> void:
	while _decoding:
		await get_tree().process_frame
	_decoding = true
	await get_tree().process_frame
	var texture: ImageTexture = _build_texture(sha256, bytes)
	_decoding = false
	if texture == null:
		return
	if not was_cached:
		_write_cache(sha256, bytes)
	texture_ready.emit(sha256, texture)


func _build_texture(sha256: String, bytes: PackedByteArray) -> ImageTexture:
	var info: ImageFileInfo = ImageFileInfo.inspect(bytes)
	if info == null:
		_fail(sha256, Failure.UNSUPPORTED_FORMAT)
		return null
	if not info.is_complete:
		_fail(sha256, Failure.CORRUPT)
		return null
	if maxi(info.size.x, info.size.y) > max_source_dimension:
		_fail(sha256, Failure.TOO_MANY_PIXELS)
		return null
	var image: Image = Image.new()
	if _load_image(image, info.format, bytes) != OK or image.is_empty():
		_fail(sha256, Failure.CORRUPT)
		return null
	image.convert(Image.FORMAT_RGBA8)
	var longest_side: int = maxi(image.get_width(), image.get_height())
	if longest_side > max_texture_dimension:
		var scale: float = float(max_texture_dimension) / float(longest_side)
		image.resize(maxi(1, roundi(image.get_width() * scale)), maxi(1, roundi(image.get_height() * scale)), Image.INTERPOLATE_LANCZOS)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _load_image(image: Image, format: ImageFileInfo.Format, bytes: PackedByteArray) -> Error:
	match format:
		ImageFileInfo.Format.PNG:
			return image.load_png_from_buffer(bytes)
		ImageFileInfo.Format.JPEG:
			return image.load_jpg_from_buffer(bytes)
		_:
			return image.load_webp_from_buffer(bytes)


func _fail(sha256: String, failure: Failure) -> void:
	texture_failed.emit(sha256, failure)


func _cache_path(sha256: String) -> String:
	return "%s/%s%s" % [cache_directory, sha256, _CACHE_EXTENSION]


func _read_cached(sha256: String) -> PackedByteArray:
	if sha256.length() != _SHA256_LENGTH:
		return PackedByteArray()
	var path: String = _cache_path(sha256)
	if not FileAccess.file_exists(path):
		return PackedByteArray()
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.size() <= max_download_bytes and _hash(bytes) == sha256:
		return bytes
	DirAccess.remove_absolute(path)
	return PackedByteArray()


func _write_cache(sha256: String, bytes: PackedByteArray) -> void:
	if DirAccess.make_dir_recursive_absolute(cache_directory) != OK:
		return
	var path: String = _cache_path(sha256)
	var temporary_path: String = path.get_basename() + _TEMPORARY_EXTENSION
	var file: FileAccess = FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_buffer(bytes)
	file.close()
	DirAccess.rename_absolute(temporary_path, path)


func _hash(bytes: PackedByteArray) -> String:
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()
