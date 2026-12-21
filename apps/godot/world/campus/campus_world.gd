## Main level: the streets around the RIWI Barranquilla campus with the visitor, touch controls and progress sync.
## The rendering is lightened on devices that cannot take the full sky, glow and lens flare, see [RenderQuality].
## The partner wall is provisionally placed in the streets until the campus building exists.
extends Node3D

@onready var _sky: Sky3D = $Sky3D
@onready var _sun: DirectionalLight3D = $Sky3D/SunLight
@onready var _sun_flare: SunFlare = $SunFlare
@onready var _visitor: Visitor = $Visitor
@onready var _touch_controls: TouchControls = $TouchControls
@onready var _session: ExperienceSession = $ExperienceSession
@onready var _debug_overlay: DebugOverlay = $DebugOverlay
@onready var _connection_indicator: ConnectionIndicator = $ConnectionIndicator
@onready var _partner_wall: PartnerWall = $PartnerWall


func _ready() -> void:
	var quality: RenderQuality = RenderQuality.new(BrowserStorage.new())
	quality.apply(self, _sky, _sun, _sun_flare)
	_partner_wall.start(quality)
	_touch_controls.look_dragged.connect(_visitor.apply_touch_look)
	_debug_overlay.bind(_visitor, _session)
	_debug_overlay.bind_partners(_partner_wall)
	_connection_indicator.bind(_session)
