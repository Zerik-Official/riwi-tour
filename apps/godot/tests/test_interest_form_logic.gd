@tool
extends McpTestSuite


func suite_name() -> String:
	return "interest_form_logic"


func _complete_draft() -> RegistrationDraft:
	var draft: RegistrationDraft = RegistrationDraft.new()
	draft.first_name = " Ana "
	draft.last_name = "Pérez"
	draft.email = "Ana@Example.com "
	draft.document_type = "cc"
	draft.document_number = "1.234 567"
	draft.phone_digits = "320 8753487"
	draft.birth_year = 2000
	draft.birth_month = 2
	draft.birth_day = 29
	draft.campus_interest = "medellin"
	draft.terms_accepted = true
	return draft


func test_days_in_month_follow_the_leap_years() -> void:
	assert_eq(BirthDate.days_in_month(2000, 2), 29)
	assert_eq(BirthDate.days_in_month(1900, 2), 28)
	assert_eq(BirthDate.days_in_month(2023, 2), 28)
	assert_eq(BirthDate.days_in_month(2023, 4), 30)
	assert_eq(BirthDate.days_in_month(2023, 12), 31)


func test_the_birth_date_is_an_iso_date_only_when_it_exists() -> void:
	assert_eq(BirthDate.to_iso(2000, 2, 29), "2000-02-29")
	assert_eq(BirthDate.to_iso(2001, 2, 29), "")
	assert_eq(BirthDate.to_iso(0, 1, 1), "")
	assert_eq(BirthDate.to_iso(2000, 0, 1), "")


func test_selectable_years_start_below_the_youngest_age() -> void:
	var years: Array[int] = BirthDate.selectable_years(2026)
	assert_eq(years[0], 2016)
	assert_eq(years.size(), BirthDate.YEARS_SHOWN)


func test_an_empty_draft_reports_every_required_field() -> void:
	var errors: Dictionary[String, String] = RegistrationDraft.new().local_errors()
	for field: String in ["first_name", "last_name", "email", "document_type", "document_number", "phone", "birth_date", "campus_interest"]:
		assert_eq(errors.get(field), "required", field)


func test_a_malformed_email_is_reported() -> void:
	var draft: RegistrationDraft = _complete_draft()
	draft.email = "ana@@example"
	assert_eq(draft.local_errors().get("email"), "invalid_format")
	draft.email = "ana@example.com"
	assert_true(draft.local_errors().is_empty())


func test_the_body_follows_the_contract() -> void:
	var body: Dictionary = _complete_draft().to_body("2026-01", "sala-1/pc-02", "uuid-1")
	assert_eq(body["first_name"], "Ana")
	assert_eq(body["email"], "ana@example.com")
	assert_eq(body["document_number"], "1234567")
	assert_eq(body["phone"], "+573208753487")
	assert_eq(body["birth_date"], "2000-02-29")
	assert_eq(body["source"], "experience")
	assert_eq(body["source_ref"], "sala-1/pc-02")
	assert_eq(body["visitor_uuid"], "uuid-1")
	assert_eq(body["terms_version"], "2026-01")
	assert_true(body["terms_accepted"])


func test_the_visitor_uuid_is_left_out_when_the_analytics_were_declined() -> void:
	var body: Dictionary = _complete_draft().to_body("2026-01", "sala-1/pc-02", "")
	assert_false(body.has("visitor_uuid"))


func test_clear_forgets_everything() -> void:
	var draft: RegistrationDraft = _complete_draft()
	draft.clear()
	assert_eq(draft.first_name, "")
	assert_eq(draft.birth_year, 0)
	assert_false(draft.terms_accepted)


func _answer(status: int, text: String) -> RegistrationResult:
	return RegistrationResult.from_response(HTTPRequest.RESULT_SUCCESS, status, text.to_utf8_buffer())


func test_a_201_is_a_created_registration() -> void:
	assert_eq(_answer(201, '{"registration_id":"r1","status":"received"}').outcome, RegistrationResult.Outcome.CREATED)


func test_a_422_carries_the_field_errors() -> void:
	var result: RegistrationResult = _answer(422, '{"code":"validation_error","errors":[{"field":"email","code":"invalid_format"},{"nope":1}]}')
	assert_eq(result.outcome, RegistrationResult.Outcome.INVALID)
	assert_eq(result.field_errors.size(), 1)
	assert_eq(result.error_codes(), ["email:invalid_format"])
	assert_false(result.can_retry())


func test_a_429_carries_the_wait_and_can_be_retried() -> void:
	var result: RegistrationResult = _answer(429, '{"code":"rate_limited","retry_after":7}')
	assert_eq(result.outcome, RegistrationResult.Outcome.RATE_LIMITED)
	assert_eq(result.retry_after_seconds, 7)
	assert_true(result.can_retry())


func test_a_503_and_a_network_error_can_be_retried() -> void:
	assert_eq(_answer(503, "").outcome, RegistrationResult.Outcome.UNAVAILABLE)
	assert_true(_answer(503, "").can_retry())
	var lost: RegistrationResult = RegistrationResult.from_response(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedByteArray())
	assert_eq(lost.outcome, RegistrationResult.Outcome.NETWORK_ERROR)
	assert_true(lost.can_retry())
	assert_eq(lost.error_codes(), ["network_error"])


func test_an_unknown_status_is_a_rejection_that_cannot_be_retried() -> void:
	var result: RegistrationResult = _answer(404, "not json")
	assert_eq(result.outcome, RegistrationResult.Outcome.REJECTED)
	assert_eq(result.error_codes(), ["http_404"])
	assert_false(result.can_retry())
