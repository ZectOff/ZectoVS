extends CanvasLayer
## Settings overlay — audio volumes and movement key rebinding.

@onready var _dim: ColorRect = $Dim
@onready var _center: CenterContainer = $Center
@onready var _panel: PanelContainer = $Center/Panel
@onready var _master_slider: HSlider = $Center/Panel/Margin/VBox/AudioBlock/MasterRow/MasterSlider
@onready var _sfx_slider: HSlider = $Center/Panel/Margin/VBox/AudioBlock/SfxRow/SfxSlider
@onready var _music_slider: HSlider = $Center/Panel/Margin/VBox/AudioBlock/MusicRow/MusicSlider
@onready var _fullscreen_check: CheckButton = $Center/Panel/Margin/VBox/DisplayBlock/FullscreenCheck
@onready var _fps_check: CheckButton = $Center/Panel/Margin/VBox/DisplayBlock/FpsCheck
@onready var _bind_list: VBoxContainer = $Center/Panel/Margin/VBox/ControlsBlock/BindList
@onready var _back_button: Button = $Center/Panel/Margin/VBox/BackButton
@onready var _rebind_hint: Label = $Center/Panel/Margin/VBox/RebindHint

var _open: bool = false
var _waiting_action: String = ""
var _bind_buttons: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 45
	_dim.visible = false
	_panel.visible = false
	_rebind_hint.visible = false
	_back_button.pressed.connect(close)
	_master_slider.value_changed.connect(func(v: float) -> void: _on_volume_changed("master_volume", v))
	_sfx_slider.value_changed.connect(func(v: float) -> void: _on_volume_changed("sfx_volume", v))
	_music_slider.value_changed.connect(func(v: float) -> void: _on_volume_changed("music_volume", v))
	_fullscreen_check.toggled.connect(func(on: bool) -> void: SaveManager.update_settings({"fullscreen": on}))
	_fps_check.toggled.connect(func(on: bool) -> void: SaveManager.update_settings({"show_fps": on}))
	EventBus.game_state_changed.connect(_on_game_state_changed)
	_setup_ui()
	_build_bind_rows()
	_set_blocking(false)


func open() -> void:
	_open = true
	_waiting_action = ""
	_rebind_hint.visible = false
	_load_values()
	_set_blocking(true)
	_dim.visible = true
	_panel.visible = true
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.92, 0.92)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_panel, "modulate:a", 1.0, 0.35)
	tween.tween_property(_panel, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK)


func close() -> void:
	if not _open:
		return
	_open = false
	_waiting_action = ""
	_rebind_hint.visible = false
	var tween := create_tween()
	tween.tween_property(_panel, "modulate:a", 0.0, 0.25)
	tween.parallel().tween_property(_panel, "scale", Vector2(0.94, 0.94), 0.25)
	tween.chain().tween_callback(func() -> void:
		_dim.visible = false
		_panel.visible = false
		_set_blocking(false)
	)


func is_open() -> bool:
	return _open


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if _waiting_action == "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		SaveManager.rebind_action(_waiting_action, event)
		_waiting_action = ""
		_rebind_hint.visible = false
		_refresh_bind_labels()
		get_viewport().set_input_as_handled()


func _setup_ui() -> void:
	MenuStyle.style_panel(_panel)
	MenuStyle.style_button(_back_button, Color(0.28, 0.32, 0.42), Color(0.38, 0.44, 0.56))
	MenuStyle.hook_button_hover(_back_button, self)
	_back_button.custom_minimum_size = Vector2(320, 56)
	_dim.color = Color(0.02, 0.04, 0.1, 0.78)


func _build_bind_rows() -> void:
	for child in _bind_list.get_children():
		child.queue_free()
	_bind_buttons.clear()

	for action: String in SaveManager.REBINDABLE_ACTIONS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_bind_list.add_child(row)

		var name_label := Label.new()
		name_label.text = SaveManager.get_action_display_name(action)
		name_label.custom_minimum_size = Vector2(120, 0)
		row.add_child(name_label)

		var key_label := Label.new()
		key_label.name = "KeyLabel"
		key_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(key_label)

		var button := Button.new()
		button.text = "Изменить"
		button.pressed.connect(_on_rebind_pressed.bind(action))
		row.add_child(button)
		_bind_buttons[action] = key_label

	_refresh_bind_labels()


func _refresh_bind_labels() -> void:
	for action: String in _bind_buttons:
		var label: Label = _bind_buttons[action]
		label.text = SaveManager.get_action_key_label(action)


func _on_rebind_pressed(action: String) -> void:
	_waiting_action = action
	_rebind_hint.visible = true
	_rebind_hint.text = "Нажми новую клавишу для: %s" % SaveManager.get_action_display_name(action)


func _load_values() -> void:
	var settings: Dictionary = SaveManager.get_settings()
	_master_slider.value = float(settings.get("master_volume", 1.0))
	_sfx_slider.value = float(settings.get("sfx_volume", 1.0))
	_music_slider.value = float(settings.get("music_volume", 1.0))
	_fullscreen_check.button_pressed = settings.get("fullscreen", true)
	_fps_check.button_pressed = settings.get("show_fps", false)
	_refresh_bind_labels()


func _on_volume_changed(key: String, value: float) -> void:
	SaveManager.update_settings({key: value})


func _on_game_state_changed(_old: GameManager.GameState, _new: GameManager.GameState) -> void:
	if _open:
		close()


func _set_blocking(block: bool) -> void:
	var filter: Control.MouseFilter = (
		Control.MOUSE_FILTER_STOP if block else Control.MOUSE_FILTER_IGNORE
	)
	_dim.mouse_filter = filter
	_center.mouse_filter = filter
	_panel.mouse_filter = filter
