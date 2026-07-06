extends CanvasLayer
## Run pause overlay — lives on Main root so mouse always works.

@onready var _dim: ColorRect = $Dim
@onready var _glow_top: ColorRect = $GlowTop
@onready var _glow_bottom: ColorRect = $GlowBottom
@onready var _center: CenterContainer = $Center
@onready var _panel: PanelContainer = $Center/Panel
@onready var _title: Label = $Center/Panel/Margin/VBox/Title
@onready var _hint: Label = $Center/Panel/Margin/VBox/Hint
@onready var _resume_button: Button = $Center/Panel/Margin/VBox/ResumeButton
@onready var _settings_button: Button = $Center/Panel/Margin/VBox/SettingsButton
@onready var _main_menu_button: Button = $Center/Panel/Margin/VBox/MainMenuButton
@onready var _quit_button: Button = $Center/Panel/Margin/VBox/QuitButton

var _is_paused: bool = false
var _ambient_tween: Tween = null


func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim.visible = false
	_glow_top.visible = false
	_glow_bottom.visible = false
	_panel.visible = false
	_set_blocking(false)
	_setup_style()
	_resume_button.pressed.connect(_on_resume_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_main_menu_button.pressed.connect(_on_main_menu_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	EventBus.game_state_changed.connect(_on_game_state_changed)


func _setup_style() -> void:
	MenuStyle.style_panel(_panel)
	MenuStyle.style_button(_resume_button, Color(0.18, 0.55, 0.95), Color(0.28, 0.72, 1.0))
	MenuStyle.style_button(_settings_button, Color(0.22, 0.38, 0.62), Color(0.3, 0.5, 0.78))
	MenuStyle.style_button(_main_menu_button, Color(0.22, 0.38, 0.62), Color(0.3, 0.5, 0.78))
	MenuStyle.style_button(_quit_button, Color(0.42, 0.14, 0.18), Color(0.62, 0.2, 0.24))
	for button: Button in [_resume_button, _settings_button, _main_menu_button, _quit_button]:
		MenuStyle.hook_button_hover(button, self)

	_title.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))
	_title.add_theme_color_override("font_shadow_color", Color(0.1, 0.2, 0.45, 0.8))
	_title.add_theme_constant_override("shadow_offset_x", 2)
	_title.add_theme_constant_override("shadow_offset_y", 3)


func _on_game_state_changed(_old: GameManager.GameState, new_state: GameManager.GameState) -> void:
	if new_state != GameManager.GameState.RUN:
		_force_close()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_pause"):
		return
	if GameManager.current_state != GameManager.GameState.RUN:
		return
	if GameManager.is_game_over_open():
		return
	if GameManager.is_settings_open():
		return
	toggle_pause()
	get_viewport().set_input_as_handled()


func _is_level_up_open() -> bool:
	if GameManager.level_up_menu != null \
		and GameManager.level_up_menu.has_method("is_open") \
		and GameManager.level_up_menu.is_open():
		return true
	if GameManager.mythic_chest_menu != null \
		and GameManager.mythic_chest_menu.has_method("is_open") \
		and GameManager.mythic_chest_menu.is_open():
		return true
	return false


func toggle_pause() -> void:
	_is_paused = not _is_paused
	var keep_run_paused: bool = _is_paused or _is_level_up_open()
	GameManager.set_run_paused(keep_run_paused)
	_dim.visible = _is_paused
	_glow_top.visible = _is_paused
	_glow_bottom.visible = _is_paused
	_panel.visible = _is_paused
	_set_blocking(_is_paused)
	if _is_paused:
		_play_open_animation()
		_start_ambient_motion()
		_resume_button.grab_focus()
	else:
		_stop_ambient_motion()


func _play_open_animation() -> void:
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.9, 0.9)
	_panel.pivot_offset = _panel.size * 0.5
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_panel, "modulate:a", 1.0, 0.35)
	tween.tween_property(_panel, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _start_ambient_motion() -> void:
	_stop_ambient_motion()
	_ambient_tween = create_tween().set_loops()
	_ambient_tween.tween_property(_glow_top, "modulate:a", 0.55, 2.4).set_trans(Tween.TRANS_SINE)
	_ambient_tween.tween_property(_glow_top, "modulate:a", 0.25, 2.4).set_trans(Tween.TRANS_SINE)
	_ambient_tween.parallel().tween_property(_glow_bottom, "modulate:a", 0.42, 2.8).set_trans(Tween.TRANS_SINE)
	_ambient_tween.parallel().tween_property(_glow_bottom, "modulate:a", 0.18, 2.8).set_trans(Tween.TRANS_SINE)


func _stop_ambient_motion() -> void:
	if _ambient_tween != null and _ambient_tween.is_valid():
		_ambient_tween.kill()
	_ambient_tween = null


func _set_blocking(block: bool) -> void:
	var filter: Control.MouseFilter = (
		Control.MOUSE_FILTER_STOP if block else Control.MOUSE_FILTER_IGNORE
	)
	_dim.mouse_filter = filter
	_glow_top.mouse_filter = filter
	_glow_bottom.mouse_filter = filter
	_center.mouse_filter = filter
	_panel.mouse_filter = filter


func _force_close() -> void:
	var should_unpause: bool = _is_paused and not _is_level_up_open()
	_is_paused = false
	_dim.visible = false
	_glow_top.visible = false
	_glow_bottom.visible = false
	_panel.visible = false
	_set_blocking(false)
	_stop_ambient_motion()
	if should_unpause:
		GameManager.set_run_paused(false)


func _on_resume_pressed() -> void:
	if _is_paused:
		toggle_pause()


func _on_settings_pressed() -> void:
	GameManager.open_settings()


func _on_main_menu_pressed() -> void:
	if GameManager.is_settings_open() and GameManager.settings_menu:
		GameManager.settings_menu.close()
	_force_close()
	GameManager.return_to_main_menu()


func _on_quit_pressed() -> void:
	_force_close()
	get_tree().quit()
