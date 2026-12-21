## Downloads Ogg Theora videos for the screens and keeps them in [code]user://[/code] keyed by their SHA-256.
##
## A file that is too heavy, does not hash to the declared value or is not an Ogg container is discarded, a file already
## in the cache is never downloaded again, and one video failing never affects the others.
class_name ScreenVideoLoader
extends Node

## Emitted when the video identified by [param sha256] is ready to be played from [param path].
signal video_ready(sha256: String, path: String)
## Emitted when the video identified by [param sha256] was discarded.
signal video_failed(sha256: String, reason: String)

const _SHA256_LENGTH: int = 64
const _OGG_MAGIC: PackedByteArray = [0x4F, 0x67, 0x67, 0x53]

## Folder in [code]user://[/code] where the downloaded files are kept.
@export var cache_directory: String = "user://screen_videos"
## Heaviest file that is downloaded or read from the cache.
@export_range(1024, 67108864, 1024, "suffix:B") var max_download_bytes: int = 8388608
## Seconds before a stalled download is given up.
@export_range(1.0, 120.0, 1.0, "suffix:s") var download_timeout: float = 30.0

var _in_flight: Dictionary[String, bool] = {}


## Queues the video at [param url] whose SHA-256 is [param sha256]; the outcome arrives through the signals.
func request(url: String, sha256: String, declared_bytes: int = 0) -> void:
	var key: String = sha256.to_lower()
	if _in_flight.has(key):
		return
	_in_flight[key] = true
	_run(url, key, declared_bytes)


func _run(url: String, sha256: String, declared_bytes: int) -> void:
	var path: String = _cache_path(sha256)
	if sha256.length() == _SHA256_LENGTH and FileAccess.file_exists(path) and _hash(FileAccess.get_file_as_bytes(path)) == sha256:
		_in_flight.erase(sha256)
		video_ready.emit(sha256, path)
		return
	if declared_bytes > max_download_bytes:
		_fail(sha256, "too_large")
		return
	var request_node: HTTPRequest = HTTPRequest.new()
	request_node.body_size_limit = max_download_bytes
	request_node.timeout = download_timeout
	add_child(request_node)
	if request_node.request(url) != OK:
		request_node.queue_free()
		_fail(sha256, "network")
		return
	var response: Array = await request_node.request_completed
	request_node.queue_free()
	var body: PackedByteArray = response[3]
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != HTTPClient.RESPONSE_OK:
		_fail(sha256, "network")
	elif body.size() > max_download_bytes:
		_fail(sha256, "too_large")
	elif _hash(body) != sha256:
		_fail(sha256, "hash_mismatch")
	elif body.slice(0, 4) != _OGG_MAGIC:
		_fail(sha256, "unsupported_format")
	elif not _write(path, body):
		_fail(sha256, "cache_write")
	else:
		_in_flight.erase(sha256)
		video_ready.emit(sha256, path)


func _fail(sha256: String, reason: String) -> void:
	_in_flight.erase(sha256)
	video_failed.emit(sha256, reason)


func _cache_path(sha256: String) -> String:
	return "%s/%s.ogv" % [cache_directory, sha256]


func _write(path: String, bytes: PackedByteArray) -> bool:
	if DirAccess.make_dir_recursive_absolute(cache_directory) != OK:
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(bytes)
	file.close()
	return true


func _hash(bytes: PackedByteArray) -> String:
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()
