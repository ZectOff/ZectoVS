extends CanvasLayer
## Level-up overlay — select upgrades one-by-one for each queued level.

const CARD_SCENE := preload("res://scenes/ui/upgrade_card.tscn")

@onready var _dim: ColorRect = $Dim
@onready var _center: CenterContainer = $Center
@onready var _panel: PanelContainer = $Center/Panel
@onready var _title: Label = $Center/Panel/Margin/VBox/Title
@onready var _cards: HBoxContainer = $Center/Panel/Margin/VBox/Cards
@onready var _confirm_button: Button = $Center/Panel/Margin/VBox/ConfirmButton

var _player: CharacterBody2D = null
var _xp_system: XpSystem = null
var _open: bool = false
var _upgrade_session: bool = false
var _selected_id: String = ""
var _selected_choice: Dictionary = {}
var _presented_level: int = 1
var _card_nodes: Array[PanelContainer] = []


func _ready() -> void:
	add_to_group("level_up_menu")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	_dim.visible = false
	_panel.visible = false
	_set_blocking(false)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_apply_panel_style()
	_apply_confirm_style()
	_set_confirm_interactive(false)
	EventBus.game_state_changed.connect(_on_game_state_changed)


func _on_game_state_changed(_old: GameManager.GameState, new_state: GameManager.GameState) -> void:
	if new_state != GameManager.GameState.RUN:
		_force_close()


func is_open() -> bool:
	return _open or _upgrade_session


func configure(player: CharacterBody2D, xp_system: XpSystem) -> void:
	_player = player
	_xp_system = xp_system
	if not xp_system.level_up_pending.is_connected(_on_level_up_pending):
		xp_system.level_up_pending.connect(_on_level_up_pending)


func _on_level_up_pending(level: int) -> void:
	if _upgrade_session:
		return
	_begin_upgrade_session(level)


func _begin_upgrade_session(level: int) -> void:
	_upgrade_session = true
	GameManager.set_run_paused(true)
	await _play_level_up_strike()
	await _present_level_choice(level)


func _present_level_choice(level: int) -> void:
	_open = true
	_selected_id = ""
	_selected_choice = {}
	_presented_level = level
	_dim.visible = true
	_panel.visible = true
	_set_confirm_interactive(false)
	_set_blocking(true)
	var remaining: int = _xp_system.get_pending_level_count() if _xp_system else 1
	if remaining > 1:
		_title.text = "Уровень %d — выбери улучшение (%d осталось)" % [level, remaining]
	else:
		_title.text = "Уровень %d — выбери улучшение" % level
	_rebuild_cards(UpgradeSystem.roll_choices(3, _player, level))


func _play_level_up_strike() -> void:
	if _player:
		LevelUpLightning.play(_player)
		await get_tree().create_timer(0.42).timeout


func _rebuild_cards(choices: Array[Dictionary]) -> void:
	_card_nodes.clear()
	for child in _cards.get_children():
		child.queue_free()

	for choice: Dictionary in choices:
		var card: PanelContainer = CARD_SCENE.instantiate()
		card.process_mode = Node.PROCESS_MODE_ALWAYS
		_cards.add_child(card)
		card.setup(choice)
		card.card_clicked.connect(_on_card_clicked)
		_card_nodes.append(card)


func _on_card_clicked(upgrade_id: String) -> void:
	_selected_id = upgrade_id
	_selected_choice = {}
	for card: PanelContainer in _card_nodes:
		if card.has_method("get_upgrade_id") and card.get_upgrade_id() == upgrade_id:
			if card.has_method("get_choice"):
				_selected_choice = card.get_choice()
		if card.has_method("set_selected") and card.has_method("get_upgrade_id"):
			card.set_selected(card.get_upgrade_id() == upgrade_id)
	_confirm_button.visible = true
	_set_confirm_interactive(true)


func _on_confirm_pressed() -> void:
	if _selected_id == "":
		return
	_apply_upgrade(_selected_id)


func _apply_upgrade(upgrade_id: String) -> void:
	if _player:
		if not _selected_choice.is_empty():
			UpgradeSystem.apply_from_choice(_player, _selected_choice, _presented_level)
		else:
			UpgradeSystem.apply(_player, upgrade_id)
		EventBus.perk_selected.emit(upgrade_id)

	if _xp_system:
		_xp_system.consume_level_up_popup()

	if _xp_system and _xp_system.has_pending_level_up():
		_selected_id = ""
		_selected_choice = {}
		_set_confirm_interactive(false)
		for card: PanelContainer in _card_nodes:
			if card.has_method("set_selected"):
				card.set_selected(false)
		await _play_level_up_strike()
		await _present_level_choice(_xp_system.peek_pending_level())
		return

	_end_upgrade_session()


func _end_upgrade_session() -> void:
	_upgrade_session = false
	_close_menu()


func _close_menu() -> void:
	_open = false
	_selected_id = ""
	_selected_choice = {}
	GameManager.set_run_paused(false)
	_dim.visible = false
	_panel.visible = false
	_set_confirm_interactive(false)
	_set_blocking(false)


func _set_blocking(block: bool) -> void:
	var filter: Control.MouseFilter = (
		Control.MOUSE_FILTER_STOP if block else Control.MOUSE_FILTER_IGNORE
	)
	_dim.mouse_filter = filter
	_center.mouse_filter = filter
	_panel.mouse_filter = filter


func _force_close() -> void:
	if not _open and not _upgrade_session:
		return
	_upgrade_session = false
	if _xp_system:
		while _xp_system.has_pending_level_up():
			_xp_system.consume_level_up_popup()
	_close_menu()


func _apply_panel_style() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.14, 0.94)
	style.border_color = Color(0.42, 0.58, 0.95, 0.75)
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.shadow_color = Color(0.15, 0.35, 0.85, 0.35)
	style.shadow_size = 18
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	_panel.add_theme_stylebox_override("panel", style)
	_dim.color = Color(0.02, 0.04, 0.1, 0.78)


func _apply_confirm_style() -> void:
	_confirm_button.custom_minimum_size = Vector2(220, 48)
	_confirm_button.add_theme_font_size_override("font_size", 20)
	_confirm_button.add_theme_color_override("font_color", Color(0.95, 1.0, 0.95, 1.0))
	_confirm_button.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.62, 1.0))

	var enabled := StyleBoxFlat.new()
	enabled.bg_color = Color(0.2, 0.55, 0.35, 1.0)
	enabled.border_color = Color(0.45, 0.95, 0.6, 1.0)
	enabled.set_border_width_all(2)
	enabled.set_corner_radius_all(8)
	_confirm_button.add_theme_stylebox_override("normal", enabled)

	var hover := enabled.duplicate()
	hover.bg_color = Color(0.28, 0.68, 0.45, 1.0)
	_confirm_button.add_theme_stylebox_override("hover", hover)
	_confirm_button.add_theme_stylebox_override("pressed", hover)

	var disabled := StyleBoxFlat.new()
	disabled.bg_color = Color(0.16, 0.18, 0.22, 1.0)
	disabled.border_color = Color(0.28, 0.3, 0.36, 1.0)
	disabled.set_border_width_all(2)
	disabled.set_corner_radius_all(8)
	_confirm_button.add_theme_stylebox_override("disabled", disabled)


func _set_confirm_interactive(enabled: bool) -> void:
	_confirm_button.disabled = not enabled
	_confirm_button.visible = true
	_confirm_button.modulate = Color.WHITE if enabled else Color(0.82, 0.84, 0.88, 1.0)
