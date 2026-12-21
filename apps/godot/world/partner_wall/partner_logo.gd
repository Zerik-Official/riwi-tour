## One partner of the list served by [code]GET /experience/partners[/code]: its identity and the logo file to show.
class_name PartnerLogo
extends RefCounted

const _SHA256_LENGTH: int = 64

## Identifier of the partner in the backend.
var id: String
## Display name of the partner.
var partner_name: String
## Absolute URL of the logo file.
var url: String
## Lowercase hexadecimal SHA-256 of the logo file.
var sha256: String
## Size in bytes announced for the logo file.
var bytes: int


## Builds a partner from one element of the [code]partners[/code] array of the response. Returns [code]null[/code]
## when the element lacks a logo URL or a valid SHA-256, so the rest of the list can still be used.
static func from_dictionary(data: Dictionary) -> PartnerLogo:
	var logo: Variant = data.get("logo")
	if not logo is Dictionary:
		return null
	var logo_data: Dictionary = logo
	var url: String = str(logo_data.get("url", ""))
	var sha256: String = str(logo_data.get("sha256", "")).to_lower()
	if not (url.begins_with("https://") or url.begins_with("http://")):
		return null
	if sha256.length() != _SHA256_LENGTH or not sha256.is_valid_hex_number():
		return null
	var partner: PartnerLogo = PartnerLogo.new()
	partner.id = str(data.get("id", ""))
	partner.partner_name = str(data.get("name", ""))
	partner.url = url
	partner.sha256 = sha256
	partner.bytes = int(logo_data.get("bytes", 0))
	return partner
