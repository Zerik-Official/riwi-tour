## Main level: the streets around the RIWI Barranquilla campus with the visitor, touch controls and progress sync.
## The rendering is lightened on devices that cannot take the full sky, glow and lens flare, see [RenderQuality].
## The day cycle and the weather follow Barranquilla, see [EnvironmentSync].
extends Node3D

@onready var _sky: Sky3D = $Sky3D
@onready var _sun: DirectionalLight3D = $Sky3D/SunLight
@onready var _sun_flare: SunFlare = $SunFlare
@onready var _visitor: Visitor = $Visitor
@onready var _touch_controls: TouchControls = $TouchControls
@onready var _session: ExperienceSession = $ExperienceSession
@onready var _debug_overlay: DebugOverlay = $DebugOverlay
@onready var _connection_indicator: ConnectionIndicator = $ConnectionIndicator
@onready var _environment_sync: EnvironmentSync = $EnvironmentSync
@onready var _rain: RainEffect = $RainEffect


func _ready() -> void:
	var quality: RenderQuality = RenderQuality.new(BrowserStorage.new())
	var world_environment: WorldEnvironment = quality.apply(self, _sky, _sun, _sun_flare)
	_environment_sync.start(quality, world_environment, _sun, _sun_flare, _rain)
	_touch_controls.look_dragged.connect(_visitor.apply_touch_look)
	_debug_overlay.bind(_visitor, _session, _environment_sync)
	_connection_indicator.bind(_session)
