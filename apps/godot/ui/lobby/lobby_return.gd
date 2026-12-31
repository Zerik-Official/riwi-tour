## Button of the installed game that leaves the world and goes back to the [Lobby], where the quality and the analytics
## permission are changed. The back button of Android does the same. The web page has its own controls, so there it
## does not exist.
class_name LobbyReturn
extends CanvasLayer

## Emitted before the world is left.
signal leaving

@onready var _button: Button = $Button


func _ready() -> void:
	if not OS.has_feature("installed"):
		queue_free()
		return
	UiTranslations.ensure_registered()
	_button.text = tr(&"lobby.settings")
	_button.pressed.connect(_leave)
	get_tree().quit_on_go_back = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_leave()


func _leave() -> void:
	leaving.emit()
	StartupWatch.finish()
	get_tree().quit_on_go_back = true
	get_tree().change_scene_to_file(Lobby.SCENE_PATH)
