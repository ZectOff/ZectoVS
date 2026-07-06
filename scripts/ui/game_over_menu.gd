extends CanvasLayer
## Death sequence overlay — wound, fall, bleed, then game over choices.

signal sequence_finished

@onready var _dim: ColorRect = $Dim
@onready var _title: Label = $Title
@onready var _buttons: VBoxContainer = $Buttons
@onready var _retry_button: Button = $Buttons/RetryButton
@onready var _menu_button: Button = $Buttons/MenuButton

var _open: bool = false
var _kill_count: int = 0
var _busy: bool = false


func _ready() -> void:
	add_to_group("game_over_menu")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	_dim.visible = false
	_title.visible = false
	_buttons.visible = false
	_title.modulate.a = 0.0
	_buttons.modulate.a = 0.0
	_retry_button.pressed.connect(_on_retry_pressed)
	_menu_button.pressed.connect(_on_menu_pressed)
	EventBus.game_state_changed.connect(_on_game_state_changed)
	_setup_ui()
	_set_blocking(false)


func is_open() -> bool:
	return _open


func begin_death_sequence(player: Node, kill_count: int) -> void:
	if _busy or _open:
		return
	_busy = true
	_open = true
	_kill_count = kill_count

	GameManager.set_run_paused(true)
	_close_other_overlays()
	GameManager.set_run_paused(true)
	_dim.visible = true
	_dim.modulate.a = 0.0
	_title.visible = false
	_buttons.visible = false
	_title.modulate.a = 0.0
	_buttons.modulate.a = 0.0
	_set_blocking(true)

	var dim_tween := create_tween()
	dim_tween.tween_property(_dim, "modulate:a", 1.0, 0.35)

	if player != null and player.has_method("begin_death"):
		await player.begin_death()
	else:
		await get_tree().create_timer(1.4).timeout

	SaveManager.record_run_end(_kill_count, false)
	EventBus.run_ended.emit(false)

	_title.visible = true
	_title.scale = Vector2(0.82, 0.82)
	var title_tween := create_tween().set_parallel(true)
	title_tween.tween_property(_title, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)
	title_tween.tween_property(_title, "scale", Vector2.ONE, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await title_tween.finished
	await get_tree().create_timer(0.15).timeout

	_buttons.visible = true
	_retry_button.scale = Vector2(0.85, 0.85)
	_menu_button.scale = Vector2(0.85, 0.85)
	var btn_tween := create_tween().set_parallel(true)
	btn_tween.tween_property(_buttons, "modulate:a", 1.0, 0.45)
	btn_tween.tween_property(_retry_button, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK)
	btn_tween.tween_property(_menu_button, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK)
	await btn_tween.finished

	_busy = false
	sequence_finished.emit()


func _close_other_overlays() -> void:
	if GameManager.pause_menu and GameManager.pause_menu.has_method("_force_close"):
		GameManager.pause_menu._force_close()
	if GameManager.level_up_menu and GameManager.level_up_menu.has_method("_force_close"):
		GameManager.level_up_menu._force_close()
	if GameManager.mythic_chest_menu and GameManager.mythic_chest_menu.has_method("_force_close"):
		GameManager.mythic_chest_menu._force_close()


func _on_retry_pressed() -> void:
	if _busy:
		return
	_play_restart_sequence()


func _play_restart_sequence() -> void:
	_busy = true
	_retry_button.disabled = true
	_menu_button.disabled = true
	_title.visible = false
	_buttons.visible = false
	_dim.visible = false
	_set_blocking(false)
	_open = false

	var arena: Node = GameManager.get_run_arena()
	var death_position: Vector2 = ArenaConfig.CENTER
	if arena != null:
		death_position = arena._death_position

	if arena != null and arena.get("_player") != null:
		GameManager.save_run_upgrades(arena.get("_player"))

	if arena != null and arena.has_method("play_black_hole_consumption"):
		await arena.play_black_hole_consumption()

	GameManager.prepare_restart_emergence(ArenaConfig.CENTER)
	GameManager.reload_run()
	await GameManager.run_emergence_finished
	_finish_restart()


func _on_menu_pressed() -> void:
	if _busy:
		return
	_close_to_main_menu()


func _finish_restart() -> void:
	_open = false
	_busy = false
	_set_blocking(false)
	_dim.visible = false
	_title.visible = false
	_buttons.visible = false
	_retry_button.disabled = false
	_menu_button.disabled = false
	GameManager.set_run_paused(false)


func _close_to_main_menu() -> void:
	_open = false
	_busy = false
	_set_blocking(false)
	_dim.visible = false
	_title.visible = false
	_buttons.visible = false
	GameManager.set_run_paused(false)
	GameManager.return_to_main_menu()


func _on_game_state_changed(_old: GameManager.GameState, new_state: GameManager.GameState) -> void:
	if new_state != GameManager.GameState.RUN and _open:
		_open = false
		_busy = false
		_set_blocking(false)
		_dim.visible = false
		_title.visible = false
		_buttons.visible = false


func _set_blocking(block: bool) -> void:
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP if block else Control.MOUSE_FILTER_IGNORE
	_buttons.mouse_filter = Control.MOUSE_FILTER_STOP if block else Control.MOUSE_FILTER_IGNORE


func _setup_ui() -> void:
	_dim.color = Color(0.02, 0.04, 0.1, 0.55)
	_title.text = "Вы погибли"
	_title.add_theme_font_size_override("font_size", 72)
	_title.add_theme_color_override("font_color", Color(0.98, 0.42, 0.38, 1.0))
	_title.add_theme_color_override("font_shadow_color", Color(0.2, 0.0, 0.0, 0.85))
	_title.add_theme_constant_override("shadow_offset_x", 3)
	_title.add_theme_constant_override("shadow_offset_y", 4)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	MenuStyle.style_button(_retry_button, Color(0.18, 0.55, 0.95), Color(0.28, 0.72, 1.0))
	MenuStyle.style_button(_menu_button, Color(0.42, 0.14, 0.18), Color(0.62, 0.2, 0.24))
	MenuStyle.hook_button_hover(_retry_button, self)
	MenuStyle.hook_button_hover(_menu_button, self)
