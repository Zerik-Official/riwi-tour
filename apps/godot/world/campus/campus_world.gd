## Main level: the streets around the RIWI Barranquilla campus with the visitor, touch controls and local progress.
## The rendering is lightened on devices that cannot take the full sky, glow and lens flare, see [RenderQuality].
## The day cycle and the weather follow Barranquilla, see [EnvironmentSync].
## The partner wall is provisionally placed in the streets until the campus building exists.
## The venue room stands far from the streets and is reached only from the debug overlay for now.
extends Node3D

const _STREET: StringName = &"street"
const _SEDE: StringName = &"sede"

@onready var _sky: Sky3D = $Sky3D
@onready var _sun: DirectionalLight3D = $Sky3D/SunLight
@onready var _sun_flare: SunFlare = $SunFlare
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

var _street_position: Vector3
var _street_yaw: float


func _ready() -> void:
	var quality: RenderQuality = RenderQuality.new(BrowserStorage.new())
	var world_environment: WorldEnvironment = quality.apply(self, _sky, _sun, _sun_flare)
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


func _on_teleport_requested(destination: StringName) -> void:
	if destination == _SEDE:
		_visitor.place_at(_sede.spawn_position, 0.0, 0.0)
	else:
		_visitor.place_at(_street_position, _street_yaw, 0.0)
