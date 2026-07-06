extends CanvasLayer
## Mythic chest upgrade overlay — demonic red styling, pick one permanent ability.

signal session_finished

const CARD_SCENE := preload("res://scenes/ui/upgrade_card.tscn")

@onready var _dim: ColorRect = $Dim
@onready var _center: CenterContainer = $Center
@onready var _panel: PanelContainer = $Center/Panel
@onready var _title: Label = $Center/Panel/Margin/VBox/Title
@onready var _subtitle: Label = $Center/Panel/Margin/VBox/Subtitle
@onready var _cards: HBoxContainer = $Center/Panel/Margin/VBox/Cards
@onready var _confirm_button: Button = $Center/Panel/Margin/VBox/ConfirmButton

var _player: CharacterBody2D = null
var _open: bool = false
var _selected_id: String = ""
var _card_nodes: Array[PanelContainer] = []


func _ready() -> void:
	add_to_group("mythic_chest_menu")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 35
	_dim.visible = false
	_panel.visible = false
	_confirm_button.visible = false
	_set_blocking(false)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_apply_panel_style()
	_apply_confirm_style()
	EventBus.game_state_changed.connect(_on_game_state_changed)


func _on_game_state_changed(_old: GameManager.GameState, new_state: GameManager.GameState) -> void:
	if new_state != GameManager.GameState.RUN:
		_force_close()


func is_open() -> bool:
	return _open


func open_for_player(player: CharacterBody2D) -> void:
	if _open:
		return
	_player = player
	_open = true
	_selected_id = ""
	GameManager.set_run_paused(true)
	_dim.visible = true
	_panel.visible = true
	_confirm_button.visible = false
	_set_blocking(true)
	_title.text = "Мифический сундук"
	_subtitle.text = "Выбери одну вечную силу"
	_rebuild_cards(UpgradeSystem.roll_mythic_choices(3))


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
	for card: PanelContainer in _card_nodes:
		if card.has_method("set_selected") and card.has_method("get_upgrade_id"):
			card.set_selected(card.get_upgrade_id() == upgrade_id)
	_confirm_button.visible = true
	_confirm_button.disabled = false


func _on_confirm_pressed() -> void:
	if _selected_id == "":
		return
	if _player:
		UpgradeSystem.apply_mythic(_player, _selected_id)
		EventBus.perk_selected.emit(_selected_id)
	_close_menu()


func _close_menu() -> void:
	_open = false
	_selected_id = ""
	GameManager.set_run_paused(false)
	_dim.visible = false
	_panel.visible = false
	_confirm_button.visible = false
	_set_blocking(false)
	session_finished.emit()


func _force_close() -> void:
	if not _open:
		return
	_close_menu()


func _set_blocking(block: bool) -> void:
	var filter: Control.MouseFilter = (
		Control.MOUSE_FILTER_STOP if block else Control.MOUSE_FILTER_IGNORE
	)
	_dim.mouse_filter = filter
	_center.mouse_filter = filter
	_panel.mouse_filter = filter


func _apply_panel_style() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.03, 0.05, 0.97)
	style.border_color = Color(0.92, 0.18, 0.12, 0.95)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	_panel.add_theme_stylebox_override("panel", style)
	_title.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32, 1.0))
	_subtitle.add_theme_color_override("font_color", Color(0.95, 0.7, 0.65, 1.0))


func _apply_confirm_style() -> void:
	_confirm_button.custom_minimum_size = Vector2(240, 50)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.45, 0.08, 0.1, 1.0)
	style.border_color = Color(1.0, 0.35, 0.22, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	_confirm_button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.bg_color = Color(0.62, 0.12, 0.14, 1.0)
	_confirm_button.add_theme_stylebox_override("hover", hover)
	_confirm_button.add_theme_font_size_override("font_size", 20)
	_confirm_button.add_theme_color_override("font_color", Color(1.0, 0.88, 0.82, 1.0))
