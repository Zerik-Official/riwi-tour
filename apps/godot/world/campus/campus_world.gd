## Main level: the streets around the RIWI Barranquilla campus with the visitor, touch controls and local progress.
## The rendering is lightened on devices that cannot take the full sky, glow and lens flare, see [RenderQuality].
## The day cycle and the weather follow Barranquilla, see [EnvironmentSync].
## The rain wets the streets and leaves puddles, see [WetGround].
## The trees of the streets and of the Fábrica sway in the wind, see [FoliageWind].
## The streets light up at night, see [NightLights], and sound, see [Soundscape], [RainSounds], [Footsteps] and
## [InteractionSounds].
## The partner wall is hidden and disabled, with its collision, until it gets a place that does not block the campus.
## The computers of the software factory are used through [ComputerFocus].
## In the installed game a button opens the [SettingsPanel]. The [GraphicsOptions] apply while the experience runs.
## The debug overlay changes the weather and the time, and takes the visitor to the software factory or up in the air over
## the campus.
extends Node3D

const _STREET: StringName = &"street"
const _SEDE: StringName = &"sede"
const _AERIAL: StringName = &"aerial"
const _AERIAL_POSITION: Vector3 = Vector3(24.0, 44.0, -16.0)
const _AERIAL_TARGET: Vector3 = Vector3(-24.0, 0.0, 24.0)
const _INDOOR_SHADOW_DISTANCE: float = 25.0
## Share of the shadow distance drawn sharp near the camera. A smaller share under the roof keeps the edges of the sun
## clean on the sides of the windows; in the street it would mark the walls with stripes.
const _STREET_SHARP_SHADOW: float = 0.2
const _ROOFED_SHARP_SHADOW: float = 0.06
## Seconds drawing the world after which its start counts as finished, see [StartupWatch].
const _STABLE_SECONDS: float = 5.0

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
@onready var _wet_ground: WetGround = $WetGround
@onready var _page_bridge: PageBridge = $PageBridge
@onready var _analytics: AnalyticsSession = $AnalyticsSession
@onready var _partner_wall: PartnerWall = $PartnerWall
@onready var _sede: SedeLevel = $SedeLevel
@onready var _computer_focus: ComputerFocus = $ComputerFocus
@onready var _interest_form: InterestForm = $InterestForm
@onready var _display_director: DisplayDirector = $DisplayDirector
@onready var _room_tracker: RoomTracker = $RoomTracker
@onready var _night_lights: NightLights = $NightLights
@onready var _soundscape: Soundscape = $Soundscape
@onready var _rain_sounds: RainSounds = $RainSounds
@onready var _footsteps: Footsteps = $Footsteps
@onready var _interaction_sounds: InteractionSounds = $InteractionSounds
@onready var _settings: SettingsPanel = $SettingsPanel

var _quality: RenderQuality
var _street_position: Vector3
var _street_yaw: float


func _ready() -> void:
	TouchScale.follow(get_window())
	var quality: RenderQuality = RenderQuality.new(BrowserStorage.new())
	_quality = quality
	var world_environment: WorldEnvironment = quality.apply(self, _sky, _sun, _sun_flare)
	GraphicsOptions.shared().changed.connect(_apply_graphics)
	_apply_graphics()
	_night_lights.start(quality)
	_exterior.model_added.connect(_night_lights.add_model)
	_exterior.model_added.connect(_interaction_sounds.add_model)
	_exterior.model_added.connect(_rain_sounds.add_model)
	_exterior.model_added.connect(_wet_ground.add_model)
	_environment_sync.night_level_changed.connect(_night_lights.set_level)
	_exterior.indoors_changed.connect(_on_indoors_changed)
	_exterior.roof_changed.connect(_on_roof_changed)
	_exterior.start(quality)
	FoliageWind.apply(_fabrica)
	_partner_wall.start(quality)
	_environment_sync.start(quality, world_environment, _sun, _sun_flare, _rain)
	_wet_ground.start(_environment_sync, quality)
	_soundscape.start(_visitor, _environment_sync)
	_rain_sounds.start(_visitor, _environment_sync)
	_footsteps.start(_visitor)
	_touch_controls.look_dragged.connect(_visitor.apply_touch_look)
	_debug_overlay.bind(_visitor, _session, _environment_sync)
	_debug_overlay.visibility_changed.connect(_on_debug_menu_toggled)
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
	_debug_overlay.set_teleports({_STREET: &"debug.street", _SEDE: &"debug.sede", _AERIAL: &"debug.aerial"})
	_debug_overlay.teleport_requested.connect(_on_teleport_requested)
	_computer_focus.computer_opened.connect(
		func(computer: Computer) -> void: _analytics.report_computer_opened(computer.device_id)
	)
	_computer_focus.computer_opened.connect(_interaction_sounds.play_computer)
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
	_exterior.model_added.connect(_display_director.add_model)
	_settings.leaving.connect(_analytics.report_exit.bind("user_exit"))
	_settings.explore_requested.connect(_debug_overlay.toggle)
	if OS.has_feature("installed"):
		_watch_first_frames()


func _watch_first_frames() -> void:
	StartupWatch.reach(StartupWatch.DRAWING)
	if RenderWarmup.is_needed():
		var warmup: RenderWarmup = RenderWarmup.create()
		add_child(warmup)
		warmup.run(self)
		await warmup.finished
	get_tree().create_timer(_STABLE_SECONDS).timeout.connect(StartupWatch.finish)


func _apply_graphics() -> void:
	GraphicsOptions.shared().apply_scale(get_viewport())
	if not _quality.has_shadow_choice():
		return
	_sun.shadow_enabled = GraphicsOptions.shared().shadows(_quality.sun_shadows())
	RoomLighting.limit_sun(_sun)


func _on_indoors_changed(is_inside: bool) -> void:
	_sun.directional_shadow_max_distance = (
		_INDOOR_SHADOW_DISTANCE if is_inside else _quality.street_shadow_distance()
	)


func _on_roof_changed(is_roofed: bool) -> void:
	_sun.directional_shadow_split_1 = _ROOFED_SHARP_SHADOW if is_roofed else _STREET_SHARP_SHADOW


func _on_debug_menu_toggled() -> void:
	_page_bridge.announce_menu(_debug_overlay.visible)
	_touch_controls.set_controls_visible(not _debug_overlay.visible and _visitor.controls_enabled)


func _on_teleport_requested(destination: StringName) -> void:
	_visitor.is_flying = destination == _AERIAL
	if destination == _AERIAL:
		var towards: Vector3 = _AERIAL_TARGET - _AERIAL_POSITION
		_visitor.place_at(_AERIAL_POSITION, atan2(-towards.x, -towards.z),
			atan2(towards.y, Vector2(towards.x, towards.z).length()))
	elif destination == _SEDE:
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
	_exterior.model_added.connect(_room_tracker.add_model)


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
