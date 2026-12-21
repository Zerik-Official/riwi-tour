@tool
extends McpTestSuite

var _saved_requests: Array[StringName] = []


func suite_name() -> String:
	return "progress_consent"


func setup() -> void:
	_saved_requests.clear()


func _state(analytics: AnalyticsSession, store: ProgressStore) -> WaitingForConsentState:
	var visitor: Visitor = Visitor.new()
	var context: SessionContext = SessionContext.new(visitor, store, "0.1.0")
	var state: WaitingForConsentState = WaitingForConsentState.new(context, analytics)
	state.transition_requested.connect(func(next: StringName) -> void: _saved_requests.append(next))
	return state


func test_nothing_is_read_before_the_decision() -> void:
	var store: ProgressStore = ProgressStore.new(BrowserStorage.new())
	var analytics: AnalyticsSession = AnalyticsSession.new()
	var state: WaitingForConsentState = _state(analytics, store)
	state.enter()
	assert_eq(_saved_requests.size(), 0)
	assert_eq(state._context.local_progress, null)
	assert_false(state._context.is_persisting)


func test_accepting_loads_the_progress_and_goes_to_the_choice() -> void:
	var store: ProgressStore = ProgressStore.new(BrowserStorage.new())
	var analytics: AnalyticsSession = AnalyticsSession.new()
	var state: WaitingForConsentState = _state(analytics, store)
	state.enter()
	analytics.decided.emit(true)
	assert_true(state._context.is_persisting)
	assert_eq(_saved_requests, [ChoosingProgressState.STATE_NAME])


func test_declining_skips_the_saved_progress_and_does_not_persist() -> void:
	var store: ProgressStore = ProgressStore.new(BrowserStorage.new())
	var analytics: AnalyticsSession = AnalyticsSession.new()
	var state: WaitingForConsentState = _state(analytics, store)
	state.enter()
	analytics.decided.emit(false)
	assert_false(state._context.is_persisting)
	assert_eq(state._context.local_progress, null)
	assert_eq(_saved_requests, [ActiveSessionState.STATE_NAME])
