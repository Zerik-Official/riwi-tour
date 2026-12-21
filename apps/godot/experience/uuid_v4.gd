## Random UUID v4 values in the lowercase canonical form.
class_name UuidV4
extends RefCounted

const _PATTERN: String = "^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$"


## Returns a new UUID v4 built from cryptographically secure random bytes.
static func generate() -> String:
	var bytes: PackedByteArray = Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 0x0f) | 0x40
	bytes[8] = (bytes[8] & 0x3f) | 0x80
	var hex: String = bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [
		hex.substr(0, 8), hex.substr(8, 4), hex.substr(12, 4), hex.substr(16, 4), hex.substr(20, 12)
	]


## Returns [code]true[/code] when [param value] is a lowercase UUID v4 in canonical form.
static func is_valid(value: String) -> bool:
	return RegEx.create_from_string(_PATTERN).search(value) != null
