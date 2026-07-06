extends PanelContainer
## Clickable upgrade card with rarity styling and selection animations.

signal card_clicked(upgrade_id: String)

const NORMAL_SCALE := Vector2.ONE
const SELECTED_SCALE := Vector2(1.12, 1.12)

const TIER_STYLES: Array[Dictionary] = [
	{
		"name": "Редкий",
		"bg": Color(0.07, 0.12, 0.28, 0.97),
		"bg_sel": Color(0.1, 0.18, 0.38, 1.0),
		"border": Color(0.35, 0.72, 1.0, 0.95),
		"border_sel": Color(0.55, 0.9, 1.0, 1.0),
		"glow": Color(0.2, 0.55, 1.0, 0.35),
		"title": Color(0.72, 0.9, 1.0, 1.0),
		"detail": Color(0.55, 0.78, 0.98, 1.0),
	},
	{
		"name": "Эпический",
		"bg": Color(0.14, 0.07, 0.26, 0.97),
		"bg_sel": Color(0.2, 0.1, 0.36, 1.0),
		"border": Color(0.72, 0.35, 1.0, 0.95),
		"border_sel": Color(0.9, 0.55, 1.0, 1.0),
		"glow": Color(0.62, 0.25, 1.0, 0.38),
		"title": Color(0.9, 0.72, 1.0, 1.0),
		"detail": Color(0.78, 0.62, 0.98, 1.0),
	},
	{
		"name": "Легендарный",
		"bg": Color(0.24, 0.16, 0.04, 0.97),
		"bg_sel": Color(0.32, 0.22, 0.06, 1.0),
		"border": Color(1.0, 0.82, 0.22, 0.98),
		"border_sel": Color(1.0, 0.92, 0.45, 1.0),
		"glow": Color(1.0, 0.75, 0.15, 0.42),
		"title": Color(1.0, 0.9, 0.45, 1.0),
		"detail": Color(0.98, 0.82, 0.5, 1.0),
	},
]

@onready var _icon: TextureRect = $Margin/VBox/IconWrap/Icon
@onready var _title: Label = $Margin/VBox/Title
@onready var _detail: Label = $Margin/VBox/Detail
@onready var _button: Button = $ClickButton
@onready var _badge: Label = $Margin/VBox/RarityBadge
@onready var _glow: ColorRect = $Glow
@onready var _shine: ColorRect = $Shine

var _upgrade_id: String = ""
var _choice: Dictionary = {}
var _selected: bool = false
var _is_mythic: bool = false
var _rarity_tier: int = 0
var _scale_tween: Tween = null
var _pulse_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_glow.visible = false
	_shine.visible = false
	_button.pressed.connect(_on_pressed)
	resized.connect(_update_pivot)


func setup(choice: Dictionary) -> void:
	_choice = choice.duplicate()
	_upgrade_id = choice.get("id", "")
	_title.text = choice.get("title", "")
	_detail.text = choice.get("detail", "")
	_is_mythic = choice.get("style", "") == "mythic"
	_rarity_tier = int(choice.get("rarity_tier", 0))
	_badge.text = choice.get("rarity_name", TIER_STYLES[clampi(_rarity_tier, 0, 2)].name)
	var icon_path: String = choice.get("icon", "")
	if icon_path != "":
		_icon.texture = load(icon_path)
		_icon.modulate = Color.WHITE
	_apply_rarity_colors(false)
	set_selected(false)


func get_upgrade_id() -> String:
	return _upgrade_id


func get_choice() -> Dictionary:
	return _choice


func set_selected(selected: bool) -> void:
	_selected = selected
	_update_pivot()
	if _scale_tween:
		_scale_tween.kill()
	if _pulse_tween:
		_pulse_tween.kill()

	_apply_rarity_colors(selected)

	_scale_tween = create_tween()
	_scale_tween.set_trans(Tween.TRANS_BACK)
	_scale_tween.set_ease(Tween.EASE_OUT)
	if selected:
		_scale_tween.tween_property(self, "scale", SELECTED_SCALE, 0.22)
		_start_selection_fx()
	else:
		_glow.visible = false
		_shine.visible = false
		modulate = Color.WHITE
		_scale_tween.tween_property(self, "scale", NORMAL_SCALE, 0.14)


func _start_selection_fx() -> void:
	_glow.visible = true
	_shine.visible = true
	_glow.modulate.a = 0.65
	_shine.modulate.a = 0.0

	_pulse_tween = create_tween()
	_pulse_tween.set_loops()
	_pulse_tween.tween_property(_glow, "modulate:a", 0.95, 0.45)
	_pulse_tween.tween_property(_glow, "modulate:a", 0.45, 0.45)

	var flash := create_tween()
	flash.tween_property(_shine, "modulate:a", 0.55, 0.12)
	flash.tween_property(_shine, "modulate:a", 0.0, 0.28)
	flash.tween_property(self, "modulate", Color(1.08, 1.06, 1.0, 1.0), 0.1)
	flash.tween_property(self, "modulate", Color.WHITE, 0.18)


func _apply_rarity_colors(selected: bool) -> void:
	if _is_mythic:
		_apply_mythic_style(selected)
		return
	if _rarity_tier < 0:
		_apply_common_style(selected)
		return

	var tier_data: Dictionary = TIER_STYLES[clampi(_rarity_tier, 0, TIER_STYLES.size() - 1)]
	var style := StyleBoxFlat.new()
	style.bg_color = tier_data.bg_sel if selected else tier_data.bg
	style.border_color = tier_data.border_sel if selected else tier_data.border
	style.set_border_width_all(4 if selected else 2)
	style.set_corner_radius_all(12)
	style.shadow_color = tier_data.glow
	style.shadow_size = 10 if selected else 4
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	add_theme_stylebox_override("panel", style)

	_title.add_theme_color_override("font_color", tier_data.title)
	_detail.add_theme_color_override("font_color", tier_data.detail)
	_badge.add_theme_color_override("font_color", tier_data.border_sel)
	_glow.color = tier_data.glow
	_shine.color = Color(tier_data.border_sel.r, tier_data.border_sel.g, tier_data.border_sel.b, 0.35)


func _apply_common_style(selected: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.14, 0.1, 0.96) if not selected else Color(0.1, 0.2, 0.14, 1.0)
	style.border_color = Color(0.4, 0.9, 0.55, 0.9) if not selected else Color(0.55, 1.0, 0.7, 1.0)
	style.set_border_width_all(4 if selected else 2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	add_theme_stylebox_override("panel", style)
	_title.add_theme_color_override("font_color", Color(0.75, 1.0, 0.82, 1.0))
	_detail.add_theme_color_override("font_color", Color(0.6, 0.88, 0.7, 1.0))
	_badge.add_theme_color_override("font_color", Color(0.5, 0.95, 0.65, 1.0))
	_glow.color = Color(0.3, 0.9, 0.45, 0.3)


func _apply_mythic_style(selected: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.28, 0.06, 0.08, 1.0) if selected else Color(0.2, 0.05, 0.07, 0.97)
	style.border_color = Color(1.0, 0.45, 0.18, 1.0) if selected else Color(0.78, 0.2, 0.16, 0.95)
	style.set_border_width_all(4 if selected else 2)
	style.set_corner_radius_all(12)
	style.shadow_color = Color(1.0, 0.25, 0.12, 0.45)
	style.shadow_size = 12 if selected else 5
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	add_theme_stylebox_override("panel", style)
	_title.add_theme_color_override("font_color", Color(1.0, 0.65, 0.35, 1.0))
	_detail.add_theme_color_override("font_color", Color(1.0, 0.82, 0.72, 1.0))
	_badge.add_theme_color_override("font_color", Color(1.0, 0.4, 0.28, 1.0))
	_glow.color = Color(1.0, 0.2, 0.12, 0.4)


func _update_pivot() -> void:
	pivot_offset = size * 0.5


func _on_pressed() -> void:
	card_clicked.emit(_upgrade_id)
