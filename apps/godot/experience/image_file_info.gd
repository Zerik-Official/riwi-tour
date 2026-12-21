## Format and pixel size of an encoded image, read from its header without decoding it.
##
## It lets a loader refuse an image whose decoded size would be unreasonable before any memory is spent on it.
class_name ImageFileInfo
extends RefCounted

## Image formats that can be decoded.
enum Format { PNG, JPEG, WEBP }

## Detected format.
var format: Format
## Pixel size declared by the file header.
var size: Vector2i
## [code]false[/code] when the file ends before the data its format requires, which means it was cut short.
var is_complete: bool = false

const _PNG_SIGNATURE: PackedByteArray = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
const _PNG_HEADER_LENGTH: int = 24
const _WEBP_HEADER_LENGTH: int = 30
const _JPEG_NON_FRAME_MARKERS: PackedByteArray = [0xC4, 0xC8, 0xCC]
const _PNG_TRAILER: PackedByteArray = [0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82]


## Reads the header of [param bytes]. Returns [code]null[/code] when the data is not a PNG, JPEG or WebP image or its
## header is truncated.
static func inspect(bytes: PackedByteArray) -> ImageFileInfo:
	var info: ImageFileInfo = ImageFileInfo.new()
	if bytes.size() >= _PNG_SIGNATURE.size() and bytes.slice(0, _PNG_SIGNATURE.size()) == _PNG_SIGNATURE:
		info.format = Format.PNG
		info.size = _png_size(bytes)
		info.is_complete = bytes.size() >= _PNG_TRAILER.size() and bytes.slice(bytes.size() - _PNG_TRAILER.size()) == _PNG_TRAILER
	elif bytes.size() >= 3 and bytes[0] == 0xFF and bytes[1] == 0xD8 and bytes[2] == 0xFF:
		info.format = Format.JPEG
		info.size = _jpeg_size(bytes)
		info.is_complete = _jpeg_is_complete(bytes)
	elif bytes.size() >= 12 and bytes.slice(0, 4).get_string_from_ascii() == "RIFF" \
			and bytes.slice(8, 12).get_string_from_ascii() == "WEBP":
		info.format = Format.WEBP
		info.size = _webp_size(bytes)
		info.is_complete = _read_u32_le(bytes, 4) + 8 <= bytes.size()
	else:
		return null
	if info.size.x <= 0 or info.size.y <= 0:
		return null
	return info


static func _png_size(bytes: PackedByteArray) -> Vector2i:
	if bytes.size() < _PNG_HEADER_LENGTH:
		return Vector2i.ZERO
	return Vector2i(_read_u32_be(bytes, 16), _read_u32_be(bytes, 20))


static func _jpeg_size(bytes: PackedByteArray) -> Vector2i:
	var position: int = 2
	while position + 9 < bytes.size():
		if bytes[position] != 0xFF:
			return Vector2i.ZERO
		var marker: int = bytes[position + 1]
		if marker == 0xFF:
			position += 1
			continue
		var is_frame: bool = marker >= 0xC0 and marker <= 0xCF and not _JPEG_NON_FRAME_MARKERS.has(marker)
		if is_frame:
			return Vector2i(_read_u16_be(bytes, position + 7), _read_u16_be(bytes, position + 5))
		position += 2 + _read_u16_be(bytes, position + 2)
	return Vector2i.ZERO


static func _jpeg_is_complete(bytes: PackedByteArray) -> bool:
	var end: int = bytes.size()
	while end > 2 and bytes[end - 1] == 0:
		end -= 1
	return bytes[end - 2] == 0xFF and bytes[end - 1] == 0xD9


static func _webp_size(bytes: PackedByteArray) -> Vector2i:
	if bytes.size() < _WEBP_HEADER_LENGTH:
		return Vector2i.ZERO
	match bytes.slice(12, 16).get_string_from_ascii():
		"VP8X":
			return Vector2i(_read_u24_le(bytes, 24) + 1, _read_u24_le(bytes, 27) + 1)
		"VP8L":
			var packed: int = _read_u32_le(bytes, 21)
			return Vector2i((packed & 0x3FFF) + 1, ((packed >> 14) & 0x3FFF) + 1)
		"VP8 ":
			return Vector2i(_read_u16_le(bytes, 26) & 0x3FFF, _read_u16_le(bytes, 28) & 0x3FFF)
		_:
			return Vector2i.ZERO


static func _read_u16_be(bytes: PackedByteArray, offset: int) -> int:
	return (bytes[offset] << 8) | bytes[offset + 1]


static func _read_u32_be(bytes: PackedByteArray, offset: int) -> int:
	return (bytes[offset] << 24) | (bytes[offset + 1] << 16) | (bytes[offset + 2] << 8) | bytes[offset + 3]


static func _read_u16_le(bytes: PackedByteArray, offset: int) -> int:
	return bytes[offset] | (bytes[offset + 1] << 8)


static func _read_u24_le(bytes: PackedByteArray, offset: int) -> int:
	return bytes[offset] | (bytes[offset + 1] << 8) | (bytes[offset + 2] << 16)


static func _read_u32_le(bytes: PackedByteArray, offset: int) -> int:
	return bytes[offset] | (bytes[offset + 1] << 8) | (bytes[offset + 2] << 16) | (bytes[offset + 3] << 24)
