## Makes a screen mesh show the content and the power the backend decides, see [DisplayDirector].
##
## It is a reusable piece: add it to any model that has a screen mesh and give it the [member screen_id] the backend
## knows the screen by. It swaps the material of the mesh for the shared screen shader, starts with the default
## content shipped in the build and fades when the power changes. A video is only decoded while the visitor is near.
class_name DisplayScreen
extends Node

const GROUP: StringName = &"screens"
const _SHADER: Shader = preload("res://world/screens/screen.gdshader")
const _VIDEO_SIZE: Vector2i = Vector2i(640, 360)
const _MAX_PLAYING_VIDEOS: int = 2

static var _playing_videos: int = 0

## Stable id of the screen, the same one the backend uses.
@export var screen_id: String = ""
## Node that holds the screen mesh. The parent of this node when empty.
@export var target: Node
## Name of the mesh to show the content on.
@export var mesh_name: String = "Riwi_Monitor_Screen"
## Picture shown while there is nothing else to show.
@export var default_texture: Texture2D
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_seconds: float = 0.35
## Distance in meters under which a video is decoded.
@export_range(1.0, 40.0, 0.5, "suffix:m") var video_range: float = 8.0

var _mesh: MeshInstance3D
var _material: ShaderMaterial
var _power_tween: Tween
var _is_on: bool = true
var _video_path: String = ""
var _video_loops: bool = true
var _video_fit: DisplayContent.Fit = DisplayContent.Fit.COVER
var _video_viewport: SubViewport
var _timer: Timer

## Whether the screen is lit.
var is_on: bool:
	get:
		return _is_on

## Whether a video is being decoded right now.
var is_playing_video: bool:
	get:
		return _video_viewport != null


func _ready() -> void:
	add_to_group(GROUP)
	var root: Node = target if target != null else get_parent()
	_mesh = root.find_child(mesh_name, true, false) as MeshInstance3D
	if _mesh == null:
		push_error("[DisplayScreen] '%s' has no mesh named '%s'" % [screen_id, mesh_name])
		return
	_material = ShaderMaterial.new()
	_material.shader = _SHADER
	_material.set_shader_parameter(&"screen_aspect", _measure_aspect())
	_material.set_shader_parameter(&"power", 1.0)
	_mesh.material_override = _material
	show_default()
	_timer = Timer.new()
	_timer.wait_time = 0.5
	_timer.timeout.connect(_update_video_distance)
	add_child(_timer)
	_timer.start()


func _exit_tree() -> void:
	_release_video()


## Shows the picture shipped in the build.
func show_default() -> void:
	_video_path = ""
	_release_video()
	_apply_texture(default_texture, DisplayContent.Fit.COVER)


## Shows [param texture], which is an image that was downloaded.
func show_image(texture: Texture2D, fit: DisplayContent.Fit) -> void:
	_video_path = ""
	_release_video()
	_apply_texture(texture, fit)


## Plays the video saved at [param path] while the visitor is near, and shows the default picture otherwise.
func show_video(path: String, fit: DisplayContent.Fit, loops: bool) -> void:
	_video_path = path
	_video_fit = fit
	_video_loops = loops
	_release_video()
	_apply_texture(default_texture, DisplayContent.Fit.COVER)
	_update_video_distance()


## Turns the screen on or off, fading between both.
func set_on(is_lit: bool) -> void:
	_is_on = is_lit
	if _material == null:
		return
	if _power_tween != null:
		_power_tween.kill()
	_power_tween = create_tween()
	_power_tween.tween_method(
		func(value: float) -> void: _material.set_shader_parameter(&"power", value),
		float(_material.get_shader_parameter(&"power")), 1.0 if is_lit else 0.0, fade_seconds
	)


func _apply_texture(texture: Texture2D, fit: DisplayContent.Fit) -> void:
	if _material == null or texture == null:
		return
	_material.set_shader_parameter(&"content", texture)
	_material.set_shader_parameter(&"content_size", Vector2(texture.get_size()))
	_material.set_shader_parameter(&"contain", fit == DisplayContent.Fit.CONTAIN)


func _measure_aspect() -> float:
	var size: Vector3 = _mesh.get_aabb().size
	var width: float = maxf(size.x, size.z)
	return width / maxf(size.y, 0.001)


func _update_video_distance() -> void:
	if _video_path.is_empty() or _material == null:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var is_near: bool = camera != null and camera.global_position.distance_to(_mesh.global_position) <= video_range
	if is_near and _video_viewport == null and _playing_videos < _MAX_PLAYING_VIDEOS:
		_start_video()
	elif not is_near and _video_viewport != null:
		_release_video()
		_apply_texture(default_texture, DisplayContent.Fit.COVER)


func _start_video() -> void:
	var stream: VideoStreamTheora = VideoStreamTheora.new()
	stream.file = _video_path
	_video_viewport = SubViewport.new()
	_video_viewport.size = _VIDEO_SIZE
	_video_viewport.disable_3d = true
	_video_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var player: VideoStreamPlayer = VideoStreamPlayer.new()
	player.stream = stream
	player.expand = true
	player.size = Vector2(_VIDEO_SIZE)
	player.loop = _video_loops
	player.volume_db = -80.0
	_video_viewport.add_child(player)
	add_child(_video_viewport)
	player.play()
	_playing_videos += 1
	_apply_texture(_video_viewport.get_texture(), _video_fit)


func _release_video() -> void:
	if _video_viewport == null:
		return
	_video_viewport.queue_free()
	_video_viewport = null
	_playing_videos = maxi(0, _playing_videos - 1)
