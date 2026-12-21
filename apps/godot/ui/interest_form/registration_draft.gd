## What the visitor typed in the interest form, kept only in memory.
##
## It is never written to disk, to the debug overlay or to the console. The checks are only the cheap and obvious
## ones, so the visitor gets quick feedback; the backend is the authority and its answer is what decides.
class_name RegistrationDraft
extends RefCounted

## Prefix of the phone number, shown fixed in the form.
const PHONE_PREFIX: String = "+57"
## Error code of a field that was left empty.
const CODE_REQUIRED: String = "required"
## Error code of a field with a shape that cannot be right.
const CODE_INVALID_FORMAT: String = "invalid_format"
## Document types of the official form, in the order of the selector.
const DOCUMENT_TYPES: PackedStringArray = ["cc", "ti", "ce", "passport", "ppt", "other"]
## Campuses of the official form, in the order of the selector.
const CAMPUSES: PackedStringArray = ["medellin", "barranquilla", "armenia", "san_andres"]

var first_name: String = ""
var last_name: String = ""
var email: String = ""
var document_type: String = ""
var document_number: String = ""
## Digits after the fixed prefix.
var phone_digits: String = ""
var birth_year: int = 0
var birth_month: int = 0
var birth_day: int = 0
var campus_interest: String = ""
var terms_accepted: bool = false


## Returns the problems found as a dictionary from the field name of the contract to an error code.
## The dictionary is empty when the draft is worth sending.
func local_errors() -> Dictionary[String, String]:
	var errors: Dictionary[String, String] = {}
	_require(errors, "first_name", first_name)
	_require(errors, "last_name", last_name)
	_require(errors, "email", email)
	if not errors.has("email") and not _looks_like_email(email.strip_edges()):
		errors["email"] = CODE_INVALID_FORMAT
	_require(errors, "document_type", document_type)
	_require(errors, "document_number", document_number)
	_require(errors, "phone", phone_digits)
	if BirthDate.to_iso(birth_year, birth_month, birth_day).is_empty():
		errors["birth_date"] = CODE_REQUIRED
	_require(errors, "campus_interest", campus_interest)
	return errors


## Returns the body of [code]POST /registrations[/code]. [param source_ref] is the id of the computer being used and
## [param visitor_uuid] is left out of the body when it is empty, which is when the analytics were declined.
func to_body(terms_version: String, source_ref: String, visitor_uuid: String) -> Dictionary:
	var body: Dictionary = {
		"first_name": first_name.strip_edges(),
		"last_name": last_name.strip_edges(),
		"email": email.strip_edges().to_lower(),
		"document_type": document_type,
		"document_number": document_number.strip_edges().replace(" ", "").replace(".", ""),
		"phone": PHONE_PREFIX + phone_digits.strip_edges().replace(" ", ""),
		"birth_date": BirthDate.to_iso(birth_year, birth_month, birth_day),
		"campus_interest": campus_interest,
		"terms_accepted": terms_accepted,
		"terms_version": terms_version,
		"source": "experience",
	}
	if not source_ref.is_empty():
		body["source_ref"] = source_ref
	if not visitor_uuid.is_empty():
		body["visitor_uuid"] = visitor_uuid
	return body


## Forgets everything that was typed.
func clear() -> void:
	first_name = ""
	last_name = ""
	email = ""
	document_type = ""
	document_number = ""
	phone_digits = ""
	birth_year = 0
	birth_month = 0
	birth_day = 0
	campus_interest = ""
	terms_accepted = false


func _require(errors: Dictionary[String, String], field: String, value: String) -> void:
	if value.strip_edges().is_empty():
		errors[field] = CODE_REQUIRED


func _looks_like_email(value: String) -> bool:
	var at: int = value.find("@")
	if at <= 0 or at != value.rfind("@") or value.contains(" "):
		return false
	var domain: String = value.substr(at + 1)
	var dot: int = domain.rfind(".")
	return dot > 0 and dot < domain.length() - 1
