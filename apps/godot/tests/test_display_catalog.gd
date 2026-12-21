@tool
extends McpTestSuite

const _SHA: String = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"


func suite_name() -> String:
	return "display_catalog"


func _catalog_data() -> Dictionary:
	return {
		"revision": 7,
		"computers": [{"id": "sala-1/pc-01", "room": "sala-1", "power": "on"}, {"id": "sala-1/pc-02", "power": "off"}, {"nope": 1}],
		"screens": [
			{
				"id": "sala-1/monitor-01", "kind": "monitor", "computer_id": "sala-1/pc-01", "power": "on",
				"effective_power": "on",
				"content": {"type": "image", "url": "http://x/a.png", "sha256": _SHA, "bytes": 10, "width": 4, "height": 3, "fit": "contain", "loop": true},
			},
			{"id": "sala-1/tv-01", "kind": "tv", "computer_id": null, "power": "on", "effective_power": "off", "content": null},
			{"kind": "tv"},
		],
	}


func test_a_catalog_is_parsed_and_wrong_items_are_skipped() -> void:
	var catalog: DisplayCatalog = DisplayCatalog.from_dictionary(_catalog_data())
	assert_eq(catalog.revision, 7)
	assert_eq(catalog.computers_on.size(), 2)
	assert_true(catalog.computers_on["sala-1/pc-01"])
	assert_false(catalog.computers_on["sala-1/pc-02"])
	assert_eq(catalog.screens.size(), 2)


func test_the_content_and_the_effective_power_are_read() -> void:
	var catalog: DisplayCatalog = DisplayCatalog.from_dictionary(_catalog_data())
	var monitor: DisplayEntry = catalog.screens["sala-1/monitor-01"]
	assert_eq(monitor.content.kind, DisplayContent.Kind.IMAGE)
	assert_eq(monitor.content.fit, DisplayContent.Fit.CONTAIN)
	assert_eq(monitor.computer_id, "sala-1/pc-01")
	var tv: DisplayEntry = catalog.screens["sala-1/tv-01"]
	assert_true(tv.power_on)
	assert_false(tv.effective_on)
	assert_eq(tv.content, null)
	assert_eq(tv.computer_id, "")


func test_a_malformed_catalog_is_refused() -> void:
	assert_eq(DisplayCatalog.from_dictionary({"revision": 1}), null)
	assert_eq(DisplayCatalog.from_dictionary({"screens": {}, "computers": []}), null)


func test_content_without_a_usable_hash_or_type_is_dropped() -> void:
	assert_eq(DisplayContent.from_dictionary({"type": "image", "url": "http://x", "sha256": "abc"}), null)
	assert_eq(DisplayContent.from_dictionary({"type": "audio", "url": "http://x", "sha256": _SHA}), null)
	assert_eq(DisplayContent.from_dictionary({"type": "video", "url": "", "sha256": _SHA}), null)
	assert_eq(DisplayContent.from_dictionary({"type": "video", "url": "http://x", "sha256": _SHA}).kind, DisplayContent.Kind.VIDEO)
