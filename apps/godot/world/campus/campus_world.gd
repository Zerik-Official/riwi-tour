## Main level: the streets around the RIWI Barranquilla campus with the visitor, touch controls and local progress.
## The rendering is lightened on devices that cannot take the full sky, glow and lens flare, see [RenderQuality].
extends Node3D

@onready var _sky: Sky3D = $Sky3D
@onready var _sun: DirectionalLight3D = $Sky3D/SunLight
@onready var _sun_flare: SunFlare = $SunFlare
@onready var _visitor: Visitor = $Visitor
@onready var _touch_controls: TouchControls = $TouchControls
@onready var _session: ExperienceSession = $ExperienceSession
@onready var _debug_overlay: DebugOverlay = $DebugOverlay


func _ready() -> void:
	RenderQuality.new(BrowserStorage.new()).apply(self, _sky, _sun, _sun_flare)
	_touch_controls.look_dragged.connect(_visitor.apply_touch_look)
	_debug_overlay.bind(_visitor, _session)
