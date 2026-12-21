@tool
extends McpTestSuite

const _VALID_UUID: String = "3b1f6c2e-9a4d-4e0b-8c71-5d2a9e0f4b63"


func suite_name() -> String:
	return "page_bridge"


func test_generated_uuid_is_a_valid_v4() -> void:
	for i: int in 20:
		assert_true(UuidV4.is_valid(UuidV4.generate()))


func test_uuid_validation_rejects_other_shapes() -> void:
	assert_true(UuidV4.is_valid(_VALID_UUID))
	assert_false(UuidV4.is_valid(""))
	assert_false(UuidV4.is_valid(_VALID_UUID.to_upper()))
	assert_false(UuidV4.is_valid(_VALID_UUID.replace("-4e0b", "-1e0b")))
	assert_false(UuidV4.is_valid(_VALID_UUID + "0"))


func test_consent_message_is_parsed() -> void:
	var message: Dictionary = PageMessage.parse({"type": "riwi:consent", "version": 1, "analytics": true})
	assert_eq(message.get("type"), PageMessage.CONSENT)
	assert_eq(message.get("analytics"), true)


func test_parse_rejects_malformed_messages() -> void:
	assert_true(PageMessage.parse("riwi:consent").is_empty())
	assert_true(PageMessage.parse({}).is_empty())
	assert_true(PageMessage.parse({"type": "riwi:consent", "analytics": true}).is_empty())
	assert_true(PageMessage.parse({"type": "riwi:consent", "version": 2, "analytics": true}).is_empty())
	assert_true(PageMessage.parse({"type": "riwi:consent", "version": 1, "analytics": "yes"}).is_empty())
	assert_true(PageMessage.parse({"type": "riwi:unknown", "version": 1}).is_empty())
	assert_true(PageMessage.parse({"type": "riwi:layout", "version": 1, "mode": "huge"}).is_empty())
	assert_true(PageMessage.parse({"type": "riwi:locale", "version": 1, "locale": "fr"}).is_empty())
	assert_true(PageMessage.parse({"type": 5, "version": 1}).is_empty())


func test_json_numbers_are_accepted_as_version() -> void:
	var raw: Variant = JSON.parse_string('{"type":"riwi:locale","version":1,"locale":"en"}')
	assert_eq(PageMessage.parse(raw).get("locale"), "en")


func test_build_adds_type_and_version() -> void:
	var message: Dictionary = PageMessage.build(PageMessage.STATE, {"state": "active"})
	assert_eq(message["type"], "riwi:state")
	assert_eq(message["version"], 1)
	assert_eq(message["state"], "active")


func test_bridge_dispatches_only_valid_messages() -> void:
	var bridge: PageBridge = PageBridge.new()
	var received: Array = []
	bridge.consent_received.connect(func(analytics: bool) -> void: received.append(analytics))
	bridge.dispatch({"type": "riwi:consent", "version": 1, "analytics": false})
	bridge.dispatch({"type": "riwi:consent", "version": 1, "analytics": "x"})
	bridge.dispatch(null)
	assert_eq(received, [false])
	bridge.free()


func test_bridge_dispatches_layout_and_locale() -> void:
	var bridge: PageBridge = PageBridge.new()
	var layouts: Array = []
	var locales: Array = []
	bridge.layout_changed.connect(func(layout: PageBridge.Layout) -> void: layouts.append(layout))
	bridge.locale_changed.connect(func(locale: String) -> void: locales.append(locale))
	bridge.dispatch({"type": "riwi:layout", "version": 1, "mode": "collapsed"})
	bridge.dispatch({"type": "riwi:layout", "version": 1, "mode": "expanded"})
	bridge.dispatch({"type": "riwi:locale", "version": 1, "locale": "en"})
	assert_eq(layouts, [PageBridge.Layout.COLLAPSED, PageBridge.Layout.EXPANDED])
	assert_eq(locales, ["en"])
	bridge.free()


func test_identity_is_created_once_and_then_reused() -> void:
	var storage: BrowserStorage = BrowserStorage.new()
	var previous: String = storage.get_item(VisitorIdentity.STORAGE_KEY)
	storage.set_item(VisitorIdentity.STORAGE_KEY, "")
	var first: VisitorIdentity = VisitorIdentity.load_or_create(storage)
	var second: VisitorIdentity = VisitorIdentity.load_or_create(storage)
	assert_true(first.is_new)
	assert_false(second.is_new)
	assert_eq(first.uuid, second.uuid)
	storage.set_item(VisitorIdentity.STORAGE_KEY, "not-a-uuid")
	assert_true(VisitorIdentity.load_or_create(storage).is_new)
	storage.set_item(VisitorIdentity.STORAGE_KEY, previous)
