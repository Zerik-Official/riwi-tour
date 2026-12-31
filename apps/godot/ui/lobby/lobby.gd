## First screen of the installed game, made light so it opens on every device.
##
## It asks for the analytics permission, which is required to enter as on the web page, lets the visitor choose the
## graphics quality, offers the newer versions, see [GameUpdater], and loads the world showing how it goes. When the last
## start did not finish it says so, lowers the quality and shows a report to copy, see [CrashReport].
class_name Lobby
extends Control

const SCENE_PATH: String = "res://ui/lobby/lobby.tscn"
const _WORLD_PATH: String = "res://world/campus/campus_world.tscn"
## Loaded after the world, which needs it at once and would stop the screen to load it.
const _INTERIOR_PATH: String = "res://world/exterior/campus_interior.tscn"
## Part of the load that the world takes. The rooms take the rest.
const _WORLD_SHARE: float = 0.8
## Part of the bar that the load takes when [RenderWarmup] continues it.
const _LOADING_SHARE: float = 0.4
const _POLICY_URL: String = "https://riwi.io/terminos/"
const _QUALITIES: Array[RenderQuality.Tier] = [
	RenderQuality.Tier.HIGH, RenderQuality.Tier.MEDIUM, RenderQuality.Tier.LOW,
]

## Whether the next lobby goes straight to the world, after a change of quality.
static var enters_at_once: bool = false
## Keeps the rooms of the campus in memory until the world asks for them. It is shared to outlive this screen.
static var _interior: PackedScene

@onready var _title: Label = %Title
@onready var _crash_box: PanelContainer = %CrashBox
@onready var _crash_message: Label = %CrashMessage
@onready var _crash_report: Label = %CrashReport
@onready var _copy_button: Button = %CopyButton
@onready var _choice_box: VBoxContainer = %ChoiceBox
@onready var _consent: Label = %Consent
@onready var _quality_heading: Label = %QualityHeading
@onready var _qualities: HBoxContainer = %Qualities
@onready var _quality_advice: Label = %QualityAdvice
@onready var _enter_button: Button = %EnterButton
@onready var _policy_button: Button = %PolicyButton
@onready var _withdraw_button: Button = %WithdrawButton
@onready var _exit_button: Button = %ExitButton
@onready var _loading_box: VBoxContainer = %LoadingBox
@onready var _loading_label: Label = %LoadingLabel
@onready var _progress: ProgressBar = %Progress
@onready var _updater: GameUpdater = $GameUpdater

var _storage: BrowserStorage = BrowserStorage.new()
var _permission: AnalyticsConsent = AnalyticsConsent.new(_storage)
var _loading_progress: Array = []
var _world: PackedScene


func _ready() -> void:
	UiTranslations.ensure_registered()
	TouchScale.follow(get_window())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_process(false)
	_loading_box.visible = false
	_show_last_crash()
	_list_qualities()
	_apply_texts()
	_enter_button.pressed.connect(_enter)
	_policy_button.pressed.connect(OS.shell_open.bind(_POLICY_URL))
	_withdraw_button.pressed.connect(_withdraw)
	_exit_button.pressed.connect(_quit)
	_copy_button.pressed.connect(_copy_report)
	_enter_button.grab_focus()
	if enters_at_once and _permission.is_granted:
		enters_at_once = false
		_enter()
		return
	_updater.start()


func _process(_delta: float) -> void:
	var path: String = _WORLD_PATH if _world == null else _INTERIOR_PATH
	match ResourceLoader.load_threaded_get_status(path, _loading_progress):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var share: float = _loading_progress[0]
			share = share * _WORLD_SHARE if _world == null else lerpf(_WORLD_SHARE, 1.0, share)
			_progress.value = share * _loading_share()
		ResourceLoader.THREAD_LOAD_LOADED:
			if _world == null:
				_world = ResourceLoader.load_threaded_get(_WORLD_PATH)
				ResourceLoader.load_threaded_request(_INTERIOR_PATH)
				return
			set_process(false)
			_interior = ResourceLoader.load_threaded_get(_INTERIOR_PATH)
			_open_world(_world)
		_:
			set_process(false)
			_show_failure()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		StartupWatch.finish()


func _show_last_crash() -> void:
	var stage: String = StartupWatch.unfinished_stage()
	var exit: String = CrashReport.last_exit()
	_crash_box.visible = not stage.is_empty() or not exit.is_empty()
	if not _crash_box.visible:
		return
	_crash_report.text = CrashReport.compose(stage, RenderQuality.new(_storage).tier_name())
	print("[Startup] the last visit ended by itself\n%s" % _crash_report.text)
	if not stage.is_empty():
		_storage.set_item(RenderQuality.QUALITY_KEY, RenderQuality.name_of(RenderQuality.Tier.LOW))


func _list_qualities() -> void:
	var group: ButtonGroup = ButtonGroup.new()
	var current: RenderQuality.Tier = RenderQuality.new(_storage).tier
	for tier: RenderQuality.Tier in _QUALITIES:
		var button: Button = Button.new()
		button.theme_type_variation = &"ToggleButton"
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = tier == current
		button.custom_minimum_size = Vector2(0, 44)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text = tr("lobby.quality.%s" % RenderQuality.name_of(tier))
		button.pressed.connect(_storage.set_item.bind(RenderQuality.QUALITY_KEY, RenderQuality.name_of(tier)))
		_qualities.add_child(button)


func _apply_texts() -> void:
	var is_granted: bool = _permission.is_granted
	_title.text = tr(&"lobby.title")
	_consent.text = tr(&"lobby.consent_given" if is_granted else &"lobby.consent")
	_enter_button.text = tr(&"lobby.enter" if is_granted else &"lobby.accept")
	_withdraw_button.visible = is_granted
	_withdraw_button.text = tr(&"lobby.withdraw")
	_policy_button.text = tr(&"lobby.policy")
	_exit_button.text = tr(&"lobby.exit")
	_quality_heading.text = tr(&"lobby.quality")
	_quality_advice.text = tr(&"lobby.quality_advice")
	_crash_message.text = tr(&"lobby.crash")
	_copy_button.text = tr(&"lobby.copy")


func _enter() -> void:
	_permission.grant()
	_choice_box.visible = false
	_crash_box.visible = false
	_loading_box.visible = true
	_loading_label.text = tr(&"lobby.loading")
	StartupWatch.reach(StartupWatch.LOADING)
	_world = null
	if ResourceLoader.load_threaded_request(_WORLD_PATH) != OK:
		_show_failure()
		return
	set_process(true)


func _open_world(world: PackedScene) -> void:
	_progress.value = _loading_share()
	_loading_label.text = tr(&"lobby.building")
	await RenderingServer.frame_post_draw
	StartupWatch.reach(StartupWatch.BUILDING)
	get_tree().change_scene_to_packed(world)


func _loading_share() -> float:
	return _LOADING_SHARE if RenderWarmup.is_needed() else 1.0


func _show_failure() -> void:
	_crash_report.text = CrashReport.compose(StartupWatch.LOADING, RenderQuality.new(_storage).tier_name())
	StartupWatch.finish()
	_loading_box.visible = false
	_choice_box.visible = true
	_crash_box.visible = true


func _withdraw() -> void:
	_permission.withdraw()
	_apply_texts()


func _copy_report() -> void:
	DisplayServer.clipboard_set(_crash_report.text)
	_copy_button.text = tr(&"lobby.copied")


func _quit() -> void:
	StartupWatch.finish()
	get_tree().quit()
