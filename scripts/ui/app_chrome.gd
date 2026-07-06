extends CanvasLayer
## Persistent top-right close button for the whole application.

@onready var _close_button: Button = $Margin/CloseButton
@onready var _fps_label: Label = $FpsLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_close_button.pressed.connect(_on_close_pressed)
	EventBus.settings_changed.connect(_refresh_fps_visibility)
	_refresh_fps_visibility()


func _process(_delta: float) -> void:
	if not _fps_label.visible:
		return
	_fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func _refresh_fps_visibility() -> void:
	_fps_label.visible = SaveManager.is_show_fps_enabled()


func _on_close_pressed() -> void:
	get_tree().quit()
