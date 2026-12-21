## The interest form that the visitor fills in at a computer, sent to [code]POST /registrations[/code].
##
## What the visitor types lives only in memory while the form is open and is erased when it closes. The form runs as a
## [StateMachine]: editing, sending, failed (the visitor can retry) and sent. The visitor can cancel at any time.
## The backend is the authority: the form only checks what is cheap and obvious and shows what the backend returns.
class_name InterestForm
extends CanvasLayer

## Emitted when the form opens at the computer [param source_ref].
signal opened(source_ref: String)
## Emitted when the visitor accepts the terms of version [param terms_version].
signal consent_accepted(terms_version: String)
## Emitted when the backend stored the registration.
signal submitted(campus_interest: String, source_ref: String)
## Emitted when a submission failed; [param error_codes] carry no personal data.
signal failed(error_codes: Array)
## Emitted when the form closes, whatever the reason.
signal closed

const _MIN_PANEL_WIDTH: float = 280.0
const _MAX_PANEL_WIDTH: float = 520.0
const _SCREEN_MARGIN: float = 16.0
const _ERROR_COLOR: Color = Color(1.0, 0.55, 0.5)
const _FIELD_HEIGHT: float = 44.0
const _MONTH_KEYS: PackedStringArray = [
	"january", "february", "march", "april", "may", "june",
	"july", "august", "september", "october", "november", "december",
]
const _FIELD_NAMES: PackedStringArray = [
	"first_name", "last_name", "email", "document_type", "document_number", "phone", "birth_date",
	"campus_interest", "terms_accepted",
]

@onready var _client: RegistrationClient = $Client
@onready var _panel: PanelContainer = %Panel
@onready var _terms_panel: PanelContainer = %TermsPanel
@onready var _scroll: ScrollContainer = %Scroll
@onready var _title: Label = %Title
@onready var _status: Label = %StatusLabel
@onready var _buttons: HBoxContainer = %Buttons
@onready var _cancel_button: Button = %CancelButton
@onready var _submit_button: Button = %SubmitButton
@onready var _confirmation: VBoxContainer = %Confirmation
@onready var _confirmation_label: Label = %ConfirmationLabel
@onready var _close_button: Button = %CloseButton
@onready var _first_name: LineEdit = %FirstName
@onready var _last_name: LineEdit = %LastName
@onready var _email: LineEdit = %Email
@onready var _document_type: OptionButton = %DocumentType
@onready var _document_number: LineEdit = %DocumentNumber
@onready var _phone_prefix: Label = %PhonePrefix
@onready var _phone: LineEdit = %Phone
@onready var _birth_day: OptionButton = %BirthDay
@onready var _birth_month: OptionButton = %BirthMonth
@onready var _birth_year: OptionButton = %BirthYear
@onready var _campus: OptionButton = %Campus
@onready var _terms_check: CheckBox = %TermsCheck
@onready var _terms_link: Button = %TermsLink
@onready var _terms_title: Label = %TermsTitle
@onready var _terms_text: Label = %TermsText
@onready var _terms_back: Button = %TermsBackButton

var _draft: RegistrationDraft = RegistrationDraft.new()
var _machine: StateMachine
var _source_ref: String = ""
var _visitor_uuid: String = ""
var _consent_reported: bool = false
var _retry_not_before_msec: int = 0
var _pending_result: RegistrationResult = null
var _controls: Dictionary[String, Control] = {}
var _error_labels: Dictionary[String, Label] = {}
var _keyboard_height: int = 0

## Whether a backend is configured, so that the form can send registrations.
var is_available: bool:
	get:
		return _client.is_available()

## Name of the running state: [code]editing[/code], [code]sending[/code], [code]failed[/code] or [code]sent[/code].
var state_name: StringName:
	get:
		return _machine.current_state_name


func _ready() -> void:
	UiTranslations.ensure_registered()
	visible = false
	set_process_input(false)
	set_process(false)
	_bind_controls()
	_setup_fields()
	_fill_static_selectors()
	_rebuild_days()
	_connect_signals()
	_machine = StateMachine.new()
	_machine.name = "FormFlow"
	add_child(_machine)
	_machine.add_state(EditingState.new(self))
	_machine.add_state(SendingState.new(self))
	_machine.add_state(FailedState.new(self))
	_machine.add_state(SentState.new(self))
	_apply_texts()
	get_viewport().size_changed.connect(_layout)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()


func _process(_delta: float) -> void:
	var height: int = DisplayServer.virtual_keyboard_get_height()
	if height != _keyboard_height:
		_keyboard_height = height
		_layout()
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null and _scroll.is_ancestor_of(focused):
			_scroll.ensure_control_visible.call_deferred(focused)


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _terms_panel.visible:
		_show_terms(false)
	else:
		close()
	get_viewport().set_input_as_handled()


## Sets the origin of the backend, such as [code]https://host[/code]. An empty origin leaves the form unavailable.
func configure(base_url: String) -> void:
	_client.configure(base_url)


## Opens the form for the computer [param source_ref]. [param visitor_uuid] is sent with the registration and may be
## empty, which is the case when the visitor declined the analytics.
func open(source_ref: String, visitor_uuid: String) -> void:
	_source_ref = source_ref
	_visitor_uuid = visitor_uuid
	_consent_reported = false
	_draft.clear()
	_reset_controls()
	visible = true
	set_process_input(true)
	set_process(true)
	_layout()
	_machine.transition_to(EditingState.STATE_NAME)
	opened.emit(source_ref)


## Closes the form, forgets what was typed and abandons a request in flight.
func close() -> void:
	if not visible:
		return
	_client.cancel()
	_draft.clear()
	_reset_controls()
	_show_terms(false)
	visible = false
	set_process_input(false)
	set_process(false)
	closed.emit()


## Shows the form ready to be filled in. Called by [EditingState].
func show_editing() -> void:
	_set_stage(false)
	_set_fields_enabled(true)
	_submit_button.text = tr(&"form.submit")
	_set_status("")
	_apply_pending_result()
	_update_submit()
	if _controls_have_errors():
		return
	if not DisplayServer.is_touchscreen_available():
		_first_name.grab_focus()


## Checks the draft and sends it. Called by [SendingState]; falls back to editing when the draft is not worth sending.
func begin_send() -> void:
	_clear_errors()
	var errors: Dictionary[String, String] = _draft.local_errors()
	if not errors.is_empty():
		_machine.transition_to(EditingState.STATE_NAME)
		_show_field_errors(errors)
		_set_status(tr(&"form.status.check_fields"), true)
		return
	_set_fields_enabled(false)
	_set_status(tr(&"form.status.sending"))
	_update_submit()
	_client.submit(_draft.to_body(TermsNotice.VERSION, _source_ref, _visitor_uuid))


## Shows that the submission can be retried. Called by [FailedState].
func show_failed(result: RegistrationResult) -> void:
	_set_stage(false)
	_set_fields_enabled(true)
	_submit_button.text = tr(&"form.retry")
	_retry_not_before_msec = Time.get_ticks_msec() + result.retry_after_seconds * 1000
	match result.outcome:
		RegistrationResult.Outcome.RATE_LIMITED:
			_set_status(tr(&"form.status.rate_limited") % maxi(result.retry_after_seconds, 1), true)
		RegistrationResult.Outcome.UNAVAILABLE:
			_set_status(tr(&"form.status.unavailable"), true)
		_:
			_set_status(tr(&"form.status.network"), true)
	_update_submit()
	if result.retry_after_seconds > 0:
		get_tree().create_timer(result.retry_after_seconds).timeout.connect(_update_submit)


## Shows the confirmation and erases what was typed. Called by [SentState].
func show_sent() -> void:
	var campus: String = _draft.campus_interest
	_draft.clear()
	_reset_controls()
	_set_stage(true)
	_close_button.grab_focus()
	submitted.emit(campus, _source_ref)


func _bind_controls() -> void:
	_controls = {
		"first_name": _first_name, "last_name": _last_name, "email": _email, "document_type": _document_type,
		"document_number": _document_number, "phone": _phone, "birth_date": _birth_day,
		"campus_interest": _campus, "terms_accepted": _terms_check,
	}
	var fields: Node = _first_name.get_parent()
	var error_names: Dictionary[String, String] = {
		"first_name": "FirstNameError", "last_name": "LastNameError", "email": "EmailError",
		"document_type": "DocumentTypeError", "document_number": "DocumentNumberError", "phone": "PhoneError",
		"birth_date": "BirthDateError", "campus_interest": "CampusError", "terms_accepted": "TermsError",
	}
	for field: String in error_names:
		var label: Label = fields.find_child(error_names[field], true, false) as Label
		label.add_theme_color_override(&"font_color", _ERROR_COLOR)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.visible = false
		_error_labels[field] = label


func _setup_fields() -> void:
	_first_name.max_length = 80
	_last_name.max_length = 80
	_email.max_length = 254
	_email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	_document_number.max_length = 20
	_phone.max_length = 12
	_phone.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PHONE
	_phone_prefix.text = RegistrationDraft.PHONE_PREFIX
	for control: Control in _controls.values():
		control.custom_minimum_size.y = _FIELD_HEIGHT
		control.focus_entered.connect(func() -> void: _scroll.ensure_control_visible.call_deferred(control))
	for selector: OptionButton in [_birth_day, _birth_month, _birth_year]:
		selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		selector.custom_minimum_size.y = _FIELD_HEIGHT
	_terms_link.custom_minimum_size.y = _FIELD_HEIGHT
	_terms_link.flat = true


func _connect_signals() -> void:
	_first_name.text_changed.connect(func(text: String) -> void: _edit("first_name", func() -> void: _draft.first_name = text))
	_last_name.text_changed.connect(func(text: String) -> void: _edit("last_name", func() -> void: _draft.last_name = text))
	_email.text_changed.connect(func(text: String) -> void: _edit("email", func() -> void: _draft.email = text))
	_document_number.text_changed.connect(
		func(text: String) -> void: _edit("document_number", func() -> void: _draft.document_number = text)
	)
	_phone.text_changed.connect(_on_phone_changed)
	_document_type.item_selected.connect(_on_document_type_selected)
	_campus.item_selected.connect(_on_campus_selected)
	_birth_day.item_selected.connect(func(index: int) -> void: _edit("birth_date", func() -> void: _draft.birth_day = index))
	_birth_month.item_selected.connect(_on_birth_part_changed)
	_birth_year.item_selected.connect(_on_birth_part_changed)
	_terms_check.toggled.connect(_on_terms_toggled)
	_terms_link.pressed.connect(_show_terms.bind(true))
	_terms_back.pressed.connect(_show_terms.bind(false))
	_cancel_button.pressed.connect(close)
	_close_button.pressed.connect(close)
	_submit_button.pressed.connect(_on_submit_pressed)
	_client.finished.connect(_on_client_finished)


func _fill_static_selectors() -> void:
	var current_year: int = Time.get_date_dict_from_system()["year"]
	_birth_year.clear()
	_birth_year.add_item("", 0)
	for year: int in BirthDate.selectable_years(current_year):
		_birth_year.add_item(str(year), year)
	_birth_month.clear()
	_birth_month.add_item("", 0)
	for index: int in _MONTH_KEYS.size():
		_birth_month.add_item("", index + 1)
	_document_type.clear()
	_document_type.add_item("", 0)
	for index: int in RegistrationDraft.DOCUMENT_TYPES.size():
		_document_type.add_item("", index + 1)
	_campus.clear()
	_campus.add_item("", 0)
	for index: int in RegistrationDraft.CAMPUSES.size():
		_campus.add_item("", index + 1)


func _rebuild_days() -> void:
	var selected: int = _birth_day.get_selected_id() if _birth_day.item_count > 0 else 0
	var year: int = _birth_year.get_selected_id() if _birth_year.item_count > 0 else 0
	var month: int = _birth_month.get_selected_id() if _birth_month.item_count > 0 else 0
	var count: int = BirthDate.days_in_month(year if year > 0 else 2000, month if month > 0 else 1)
	_birth_day.clear()
	_birth_day.add_item(tr(&"form.day"), 0)
	for day: int in range(1, count + 1):
		_birth_day.add_item(str(day), day)
	_birth_day.select(selected if selected <= count else 0)
	_draft.birth_day = _birth_day.get_selected_id()


func _apply_texts() -> void:
	_title.text = tr(&"form.title")
	_set_caption("FirstNameCaption", &"form.first_name")
	_set_caption("LastNameCaption", &"form.last_name")
	_set_caption("EmailCaption", &"form.email")
	_set_caption("DocumentTypeCaption", &"form.document_type")
	_set_caption("DocumentNumberCaption", &"form.document_number")
	_set_caption("PhoneCaption", &"form.phone")
	_set_caption("BirthDateCaption", &"form.birth_date")
	_set_caption("CampusCaption", &"form.campus")
	_terms_check.text = tr(&"form.terms_accept")
	_terms_link.text = tr(&"form.terms_read")
	_terms_title.text = tr(&"form.terms_title")
	_terms_text.text = TermsNotice.text()
	_terms_back.text = tr(&"form.back")
	_cancel_button.text = tr(&"form.cancel")
	_close_button.text = tr(&"form.close")
	_confirmation_label.text = tr(&"form.sent")
	_submit_button.text = tr(&"form.submit")
	_document_type.set_item_text(0, tr(&"form.select"))
	_campus.set_item_text(0, tr(&"form.select"))
	_birth_month.set_item_text(0, tr(&"form.month"))
	_birth_year.set_item_text(0, tr(&"form.year"))
	_birth_day.set_item_text(0, tr(&"form.day"))
	for index: int in _MONTH_KEYS.size():
		_birth_month.set_item_text(index + 1, tr(StringName("form.month." + _MONTH_KEYS[index])))
	for index: int in RegistrationDraft.DOCUMENT_TYPES.size():
		_document_type.set_item_text(index + 1, tr(StringName("form.document_type." + RegistrationDraft.DOCUMENT_TYPES[index])))
	for index: int in RegistrationDraft.CAMPUSES.size():
		_campus.set_item_text(index + 1, tr(StringName("form.campus." + RegistrationDraft.CAMPUSES[index])))


func _set_caption(node_name: String, key: StringName) -> void:
	(_first_name.get_parent().find_child(node_name, true, false) as Label).text = tr(key)


func _layout() -> void:
	var size_px: Vector2 = Vector2(get_viewport().get_visible_rect().size)
	var width: float = clampf(size_px.x - _SCREEN_MARGIN * 2.0, _MIN_PANEL_WIDTH, _MAX_PANEL_WIDTH)
	var height: float = maxf(240.0, size_px.y - float(_keyboard_height) - _SCREEN_MARGIN * 2.0)
	for panel: Control in [_panel, _terms_panel]:
		panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
		panel.position = Vector2((size_px.x - width) / 2.0, _SCREEN_MARGIN)
		panel.size = Vector2(width, height)


func _edit(field: String, apply: Callable) -> void:
	apply.call()
	_clear_error(field)
	_update_submit()


func _on_phone_changed(text: String) -> void:
	var digits: String = ""
	for character: String in text:
		if character >= "0" and character <= "9":
			digits += character
	if digits != text:
		var caret: int = _phone.caret_column
		_phone.text = digits
		_phone.caret_column = mini(caret, digits.length())
	_edit("phone", func() -> void: _draft.phone_digits = digits)


func _on_document_type_selected(index: int) -> void:
	_edit("document_type", func() -> void:
		_draft.document_type = "" if index == 0 else RegistrationDraft.DOCUMENT_TYPES[index - 1]
	)


func _on_campus_selected(index: int) -> void:
	_edit("campus_interest", func() -> void:
		_draft.campus_interest = "" if index == 0 else RegistrationDraft.CAMPUSES[index - 1]
	)


func _on_birth_part_changed(_index: int) -> void:
	_rebuild_days()
	_edit("birth_date", func() -> void:
		_draft.birth_month = _birth_month.get_selected_id()
		_draft.birth_year = _birth_year.get_selected_id()
	)


func _on_terms_toggled(pressed: bool) -> void:
	_edit("terms_accepted", func() -> void: _draft.terms_accepted = pressed)
	if pressed and not _consent_reported:
		_consent_reported = true
		consent_accepted.emit(TermsNotice.VERSION)


func _on_submit_pressed() -> void:
	if state_name == SendingState.STATE_NAME or not _draft.terms_accepted:
		return
	_machine.transition_to(SendingState.STATE_NAME)


func _on_client_finished(result: RegistrationResult) -> void:
	if state_name != SendingState.STATE_NAME:
		return
	match result.outcome:
		RegistrationResult.Outcome.CREATED:
			_machine.transition_to(SentState.STATE_NAME)
		RegistrationResult.Outcome.INVALID, RegistrationResult.Outcome.REJECTED:
			failed.emit(result.error_codes())
			_pending_result = result
			_machine.transition_to(EditingState.STATE_NAME)
		_:
			failed.emit(result.error_codes())
			_pending_result = result
			_machine.transition_to(FailedState.STATE_NAME)


## Gives the result that [EditingState] or [FailedState] has to show.
func take_pending_result() -> RegistrationResult:
	var result: RegistrationResult = _pending_result
	_pending_result = null
	return result


func _apply_pending_result() -> void:
	var result: RegistrationResult = take_pending_result()
	if result == null:
		return
	if result.outcome == RegistrationResult.Outcome.INVALID:
		var errors: Dictionary[String, String] = {}
		for error: Dictionary in result.field_errors:
			errors[error["field"]] = error["code"]
		_show_field_errors(errors)
		_set_status(tr(&"form.status.check_fields"), true)
	else:
		_set_status(tr(&"form.status.rejected"), true)


func _show_field_errors(errors: Dictionary[String, String]) -> void:
	var first: Control = null
	for field: String in _FIELD_NAMES:
		if not errors.has(field):
			continue
		var label: Label = _error_labels[field]
		label.text = _error_text(errors[field])
		label.visible = true
		if first == null:
			first = _controls[field]
	if first != null and not DisplayServer.is_touchscreen_available():
		first.grab_focus()
	elif first != null:
		_scroll.ensure_control_visible.call_deferred(first)


func _error_text(code: String) -> String:
	var key: StringName = StringName("form.error." + code)
	var text: String = tr(key)
	return text if text != String(key) else tr(&"form.error.generic")


func _clear_error(field: String) -> void:
	if _error_labels.has(field):
		_error_labels[field].visible = false


func _clear_errors() -> void:
	for label: Label in _error_labels.values():
		label.visible = false


func _controls_have_errors() -> bool:
	for label: Label in _error_labels.values():
		if label.visible:
			return true
	return false


func _set_status(text: String, is_problem: bool = false) -> void:
	_status.text = text
	_status.visible = not text.is_empty()
	_status.add_theme_color_override(&"font_color", _ERROR_COLOR if is_problem else Color.WHITE)


func _set_stage(is_sent: bool) -> void:
	_scroll.visible = not is_sent
	_buttons.visible = not is_sent
	_title.visible = not is_sent
	_status.visible = not is_sent and not _status.text.is_empty()
	_confirmation.visible = is_sent


func _set_fields_enabled(is_enabled: bool) -> void:
	for control: Control in _controls.values():
		if control is LineEdit:
			(control as LineEdit).editable = is_enabled
		elif control is BaseButton:
			(control as BaseButton).disabled = not is_enabled
	for selector: OptionButton in [_birth_month, _birth_year]:
		selector.disabled = not is_enabled
	_terms_link.disabled = not is_enabled


func _update_submit() -> void:
	var sending: bool = is_node_ready() and _machine != null and state_name == SendingState.STATE_NAME
	var waiting: bool = Time.get_ticks_msec() < _retry_not_before_msec
	_submit_button.disabled = sending or waiting or not _draft.terms_accepted


func _reset_controls() -> void:
	_first_name.text = ""
	_last_name.text = ""
	_email.text = ""
	_document_number.text = ""
	_phone.text = ""
	_document_type.select(0)
	_campus.select(0)
	_birth_month.select(0)
	_birth_year.select(0)
	_terms_check.button_pressed = false
	_rebuild_days()
	_clear_errors()
	_retry_not_before_msec = 0
	_pending_result = null
	_status.text = ""


func _show_terms(is_shown: bool) -> void:
	_terms_panel.visible = is_shown
	if is_shown:
		_terms_back.grab_focus()
	else:
		_terms_link.grab_focus()
