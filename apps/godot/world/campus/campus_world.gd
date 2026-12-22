## Main level: the streets around the RIWI Barranquilla campus with the visitor, touch controls and local progress.
## The rendering is lightened on devices that cannot take the full sky, glow and lens flare, see [RenderQuality].
## The day cycle and the weather follow Barranquilla, see [EnvironmentSync].
## The trees of the streets and of the Fábrica sway in the wind, see [FoliageWind].
## The partner wall is hidden and disabled, with its collision, until it gets a place that does not block the campus.
## The computers of the venue room are used through [ComputerFocus].
## The venue room stands far from the streets and is reached only from the debug overlay for now.
extends Node3D

const _STREET: StringName = &"street"
const _SEDE: StringName = &"sede"

@onready var _sky: Sky3D = $Sky3D
@onready var _sun: DirectionalLight3D = $Sky3D/SunLight
@onready var _sun_flare: SunFlare = $SunFlare
@onready var _exterior: ExteriorLevel = $ExteriorLevel
@onready var _fabrica: Node3D = $FabricaLevel
@onready var _visitor: Visitor = $Visitor
@onready var _touch_controls: TouchControls = $TouchControls
@onready var _session: ExperienceSession = $ExperienceSession
@onready var _debug_overlay: DebugOverlay = $DebugOverlay
@onready var _environment_sync: EnvironmentSync = $EnvironmentSync
@onready var _rain: RainEffect = $RainEffect
@onready var _page_bridge: PageBridge = $PageBridge
@onready var _analytics: AnalyticsSession = $AnalyticsSession
@onready var _partner_wall: PartnerWall = $PartnerWall
@onready var _sede: SedeLevel = $SedeLevel
@onready var _computer_focus: ComputerFocus = $ComputerFocus
@onready var _interest_form: InterestForm = $InterestForm
@onready var _display_director: DisplayDirector = $DisplayDirector
@onready var _room_tracker: RoomTracker = $RoomTracker

var _street_position: Vector3
var _street_yaw: float


func _ready() -> void:
	var quality: RenderQuality = RenderQuality.new(BrowserStorage.new())
	var world_environment: WorldEnvironment = quality.apply(self, _sky, _sun, _sun_flare)
	_exterior.start(quality)
	FoliageWind.apply(_fabrica)
	_partner_wall.start(quality)
	_environment_sync.start(quality, world_environment, _sun, _sun_flare, _rain)
	_touch_controls.look_dragged.connect(_visitor.apply_touch_look)
	_debug_overlay.bind(_visitor, _session, _environment_sync)
	_debug_overlay.bind_analytics(_analytics)
	_analytics.set_room_provider(func() -> String: return _session.current_room)
	_session.phase_changed.connect(_analytics.set_experience_phase)
	_analytics.set_experience_phase(_session.phase)
	_page_bridge.layout_changed.connect(
		func(layout: PageBridge.Layout) -> void: _analytics.set_collapsed(layout == PageBridge.Layout.COLLAPSED)
	)
	_session.resumed.connect(_analytics.report_resumed)
	_session.restarted.connect(_analytics.report_restarted)
	_page_bridge.locale_changed.connect(UiTranslations.set_locale)
	_session.phase_changed.connect(_page_bridge.announce_state)
	_page_bridge.announce_state("loading")
	_page_bridge.announce_state(_session.phase)
	_debug_overlay.bind_partners(_partner_wall)
	_street_position = _visitor.global_position
	_street_yaw = _visitor.rotation.y
	_debug_overlay.set_teleports({_STREET: "Calle", _SEDE: "Sede"})
	_debug_overlay.teleport_requested.connect(_on_teleport_requested)
	_computer_focus.computer_opened.connect(
		func(computer: Computer) -> void: _analytics.report_computer_opened(computer.device_id)
	)
	_computer_focus.computer_closed.connect(
		func(computer: Computer, seconds_open: int) -> void:
			_analytics.report_computer_closed(computer.device_id, seconds_open)
	)
	_computer_focus.start()
	_setup_interest_form()
	_debug_overlay.bind_displays(_display_director)
	_setup_room_tracker()
	_interest_form.submitted.connect(func(_campus: String, _ref: String) -> void: _room_tracker.notify_registration_submitted())
	_display_director.start(BackendRestUrl.from_websocket_url(EnvironmentConfig.resolve_backend_url()))


func _on_teleport_requested(destination: StringName) -> void:
	if destination == _SEDE:
		_visitor.place_at(_sede.spawn_position, 0.0, 0.0)
	else:
		_visitor.place_at(_street_position, _street_yaw, 0.0)


func _setup_room_tracker() -> void:
	_room_tracker.active_seconds_provider = func() -> float: return _analytics.active_seconds
	_room_tracker.room_entered.connect(_analytics.report_room_entered)
	_room_tracker.room_exited.connect(_analytics.report_room_exited)
	_room_tracker.completed.connect(_analytics.report_experience_completed)
	_room_tracker.room_changed.connect(_session.set_current_room)
	_room_tracker.start()


func _setup_interest_form() -> void:
	_interest_form.configure(BackendRestUrl.from_websocket_url(EnvironmentConfig.resolve_backend_url()))
	_computer_focus.menu.registration_available = _interest_form.is_available
	_computer_focus.registration_requested.connect(
		func(computer: Computer) -> void:
			_computer_focus.menu.close()
			_interest_form.open(computer.device_id, _analytics.visitor_uuid)
	)
	_interest_form.closed.connect(
		func() -> void:
			if _computer_focus.state_name == UsingState.STATE_NAME:
				_computer_focus.menu.open()
	)
	_interest_form.opened.connect(_analytics.report_interest_form_opened)
	_interest_form.consent_accepted.connect(_analytics.report_consent_accepted)
	_interest_form.submitted.connect(_analytics.report_interest_form_submitted)
	_interest_form.failed.connect(_analytics.report_interest_form_failed)
