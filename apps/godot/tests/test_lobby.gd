## Checks the analytics permission of the installed game and what it remembers of a start that did not finish.
@tool
extends McpTestSuite

const _KEYS: PackedStringArray = [
	AnalyticsConsent.STORAGE_KEY, VisitorIdentity.STORAGE_KEY, AnalyticsEmitter.QUEUE_KEY, ProgressStore.STORAGE_KEY,
]

var _storage: BrowserStorage
var _saved: Dictionary[String, String] = {}
var _stage: String


func suite_name() -> String:
	return "lobby"


func setup() -> void:
	_storage = BrowserStorage.new()
	for key: String in _KEYS:
		_saved[key] = _storage.get_item(key)
	_stage = StartupWatch.unfinished_stage()


func teardown() -> void:
	for key: String in _KEYS:
		if _saved[key].is_empty():
			_storage.remove_item(key)
		else:
			_storage.set_item(key, _saved[key])
	if _stage.is_empty():
		StartupWatch.finish()
	else:
		StartupWatch.reach(_stage)


func test_nothing_is_granted_before_the_visitor_accepts() -> void:
	_storage.remove_item(AnalyticsConsent.STORAGE_KEY)
	var permission: AnalyticsConsent = AnalyticsConsent.new(_storage)
	assert_false(permission.is_granted)
	permission.grant()
	assert_true(AnalyticsConsent.new(_storage).is_granted, "The next start remembers the permission")


func test_withdrawing_deletes_the_identifier_and_the_events_but_not_the_progress() -> void:
	for key: String in _KEYS:
		_storage.set_item(key, "something")
	var permission: AnalyticsConsent = AnalyticsConsent.new(_storage)
	permission.withdraw()
	assert_false(permission.is_granted)
	assert_eq(_storage.get_item(VisitorIdentity.STORAGE_KEY), "")
	assert_eq(_storage.get_item(AnalyticsEmitter.QUEUE_KEY), "")
	assert_eq(_storage.get_item(ProgressStore.STORAGE_KEY), "something")


func test_a_start_that_does_not_finish_is_remembered() -> void:
	StartupWatch.reach(StartupWatch.BUILDING)
	assert_eq(StartupWatch.unfinished_stage(), StartupWatch.BUILDING)
	StartupWatch.finish()
	assert_eq(StartupWatch.unfinished_stage(), "")


func test_the_report_tells_the_device_and_the_stage_but_not_who_the_visitor_is() -> void:
	_storage.set_item(VisitorIdentity.STORAGE_KEY, "2f66af5a-e94e-46ab-945e-d7b63f40ea27")
	var report: String = CrashReport.compose(StartupWatch.DRAWING, "low")
	assert_true(report.contains("Quality: low · Stage: drawing"))
	assert_true(report.contains("GPU: "))
	assert_false(report.contains("2f66af5a-e94e-46ab-945e-d7b63f40ea27"))


func test_the_trace_of_a_native_crash_gives_the_signal_and_the_libraries() -> void:
	var trace: PackedByteArray = PackedByteArray([1, 200, 0])
	trace.append_array("SIGSEGV".to_ascii_buffer())
	trace.append_array([0, 7])
	trace.append_array("/vendor/lib64/egl/libGLESv2.so".to_ascii_buffer())
	trace.append_array([0, 9])
	trace.append_array("something else".to_ascii_buffer())
	assert_eq(CrashReport.trace_entries(trace), PackedStringArray(["SIGSEGV", "/vendor/lib64/egl/libGLESv2.so"]))
