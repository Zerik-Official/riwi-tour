## Checks how the desktop game reads a release, compares versions and replaces its executable.
@tool
extends McpTestSuite

const _ASSET: String = "riwi-tour-windows-x86_64.exe"
const _FOLDER: String = "user://update_test"


func suite_name() -> String:
	return "game_update"


func teardown() -> void:
	var folder: DirAccess = DirAccess.open(_FOLDER)
	if folder == null:
		return
	for file: String in folder.get_files():
		folder.remove(file)
	DirAccess.remove_absolute(_FOLDER)


func _release(tag: String, digest: String = "sha256:AB12") -> Dictionary:
	return {
		"tag_name": tag,
		"html_url": "https://example.com/release",
		"assets": [
			{"name": "other.zip"},
			{"name": _ASSET, "digest": digest, "browser_download_url": "https://example.com/game.exe"},
		],
	}


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(_FOLDER)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_a_release_gives_the_file_of_the_platform() -> void:
	var release: ReleaseInfo = ReleaseInfo.from_response(_release("v1.2.0"), _ASSET)
	assert_eq(release.version, "1.2.0")
	assert_eq(release.download_url, "https://example.com/game.exe")
	assert_eq(release.sha256, "ab12")


func test_a_release_that_cannot_be_verified_or_installed_is_ignored() -> void:
	assert_eq(ReleaseInfo.from_response(_release("v1.2.0", ""), _ASSET), null)
	assert_eq(ReleaseInfo.from_response(_release("v1.2.0"), "riwi-tour-linux-x86_64"), null)
	assert_eq(ReleaseInfo.from_response({"message": "Not Found"}, _ASSET), null)
	assert_eq(ReleaseInfo.from_response(null, _ASSET), null)


func test_versions_are_compared_as_numbers() -> void:
	var release: ReleaseInfo = ReleaseInfo.from_response(_release("v0.10.0"), _ASSET)
	assert_true(release.is_newer_than("0.9.5"))
	assert_true(release.is_newer_than("0.1.0"))
	assert_false(release.is_newer_than("0.10.0"))
	assert_false(release.is_newer_than("1.0.0"))


func test_only_the_update_argument_asks_to_replace_the_game() -> void:
	assert_eq(UpdateInstallation.requested_target(["--verbose"]), "")
	assert_eq(UpdateInstallation.requested_target(["--replace-game=C:/My games/riwi.exe"]), "C:/My games/riwi.exe")


func test_the_new_file_takes_the_place_of_the_old_one() -> void:
	var game: String = _FOLDER.path_join("game.exe")
	var package: String = UpdateInstallation.package_path(game)
	_write(game, "old")
	_write(package, "new")
	assert_eq(UpdateInstallation.replace(package, game), OK)
	assert_eq(FileAccess.get_file_as_string(game), "new")
	UpdateInstallation.clean(game)
	assert_eq(DirAccess.get_files_at(_FOLDER), PackedStringArray(["game.exe"]))


func test_a_failed_copy_leaves_the_old_game() -> void:
	var game: String = _FOLDER.path_join("game.exe")
	_write(game, "old")
	assert_ne(UpdateInstallation.replace(_FOLDER.path_join("missing.exe"), game), OK)
	assert_eq(FileAccess.get_file_as_string(game), "old")
