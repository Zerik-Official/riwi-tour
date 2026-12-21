## What the backend answered to [code]POST /registrations[/code], reduced to what the form needs.
class_name RegistrationResult
extends RefCounted

## Kind of answer.
enum Outcome {
	## The registration was stored, or it was a duplicate, which looks the same on purpose.
	CREATED,
	## One or more fields were rejected; [member field_errors] says which.
	INVALID,
	## Too many requests; the visitor can try again after [member retry_after_seconds].
	RATE_LIMITED,
	## The backend or one of its dependencies is down.
	UNAVAILABLE,
	## The request did not reach the backend or the answer did not come back.
	NETWORK_ERROR,
	## Any other answer, which the form cannot explain.
	REJECTED,
}

## Kind of answer.
var outcome: Outcome = Outcome.NETWORK_ERROR
## HTTP status, or zero when there was no answer.
var status: int = 0
## Rejected fields, each one [code]{"field": String, "code": String}[/code].
var field_errors: Array[Dictionary] = []
## Seconds the backend asked to wait before trying again, or zero.
var retry_after_seconds: int = 0


## Builds the result from the arguments of [signal HTTPRequest.request_completed].
static func from_response(result: int, http_status: int, body: PackedByteArray) -> RegistrationResult:
	var answer: RegistrationResult = RegistrationResult.new()
	answer.status = http_status
	if result != HTTPRequest.RESULT_SUCCESS:
		answer.outcome = Outcome.NETWORK_ERROR
		answer.status = 0
		return answer
	var data: Dictionary = _parse_object(body)
	match http_status:
		200, 201:
			answer.outcome = Outcome.CREATED
		422:
			answer.outcome = Outcome.INVALID
			answer.field_errors = _parse_field_errors(data.get("errors"))
		429:
			answer.outcome = Outcome.RATE_LIMITED
			answer.retry_after_seconds = maxi(0, int(data.get("retry_after", 0)))
		_:
			answer.outcome = Outcome.UNAVAILABLE if http_status >= 500 else Outcome.REJECTED
	return answer


## Returns [code]true[/code] when sending the same form again could work.
func can_retry() -> bool:
	return outcome in [Outcome.NETWORK_ERROR, Outcome.RATE_LIMITED, Outcome.UNAVAILABLE]


## Returns the codes that describe the failure, without any personal data, for the analytics.
func error_codes() -> Array:
	var codes: Array = []
	match outcome:
		Outcome.INVALID:
			for error: Dictionary in field_errors:
				codes.append("%s:%s" % [error["field"], error["code"]])
			if codes.is_empty():
				codes.append("validation_error")
		Outcome.RATE_LIMITED:
			codes.append("rate_limited")
		Outcome.UNAVAILABLE:
			codes.append("unavailable")
		Outcome.NETWORK_ERROR:
			codes.append("network_error")
		Outcome.REJECTED:
			codes.append("http_%d" % status)
	return codes


static func _parse_object(body: PackedByteArray) -> Dictionary:
	var json: JSON = JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK:
		return {}
	return json.data if json.data is Dictionary else {}


static func _parse_field_errors(raw: Variant) -> Array[Dictionary]:
	var errors: Array[Dictionary] = []
	if not raw is Array:
		return errors
	for item: Variant in raw:
		if item is Dictionary and item.get("field") is String and item.get("code") is String:
			errors.append({"field": item["field"], "code": item["code"]})
	return errors
