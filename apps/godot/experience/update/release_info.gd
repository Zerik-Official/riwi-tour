## A published version of the game for one platform, read from the answer of the GitHub releases API.
class_name ReleaseInfo
extends RefCounted

const _DIGEST_PREFIX: String = "sha256:"

## Version of the release without the leading [code]v[/code] of its tag.
var version: String
## Address of the executable.
var download_url: String
## SHA-256 of the executable in lowercase hexadecimal.
var sha256: String
## Address of the page of the release, for the visitors who have to download it by hand.
var page_url: String


## Reads [param response], the decoded body of a release, and picks its file [param asset_name]. Returns
## [code]null[/code] when the release does not carry that file or its digest, since it could not be verified.
static func from_response(response: Variant, asset_name: String) -> ReleaseInfo:
	if not response is Dictionary or not response.get("assets") is Array:
		return null
	for asset: Variant in response["assets"]:
		if not asset is Dictionary or asset.get("name") != asset_name:
			continue
		var digest: String = str(asset.get("digest", ""))
		if not digest.begins_with(_DIGEST_PREFIX):
			return null
		var release: ReleaseInfo = ReleaseInfo.new()
		release.version = str(response.get("tag_name", "")).trim_prefix("v")
		release.download_url = str(asset.get("browser_download_url", ""))
		release.sha256 = digest.trim_prefix(_DIGEST_PREFIX).to_lower()
		release.page_url = str(response.get("html_url", ""))
		return release
	return null


## Returns whether this release comes after [param current], comparing major, minor and patch as numbers.
func is_newer_than(current: String) -> bool:
	return _numbers(version) > _numbers(current)


static func _numbers(text: String) -> Vector3i:
	var parts: PackedStringArray = text.split(".")
	parts.resize(3)
	return Vector3i(parts[0].to_int(), parts[1].to_int(), parts[2].to_int())
