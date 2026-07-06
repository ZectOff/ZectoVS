extends Control
## Compact XP / level bar with teal fill.

var _fill: ColorRect
var _level_label: Label
var _bar_frame: PanelContainer

const BAR_INNER_WIDTH := 108.0
const BAR_HEIGHT := 14.0


func _ready() -> void:
	_resolve_nodes()
	_apply_frame_style()
	set_xp(0, 5, 1)


func _resolve_nodes() -> void:
	_fill = get_node_or_null("HBox/BarFrame/Margin/Track/Fill") as ColorRect
	_level_label = get_node_or_null("HBox/LevelLabel") as Label
	_bar_frame = get_node_or_null("HBox/BarFrame") as PanelContainer


func set_xp(current: int, needed: int, level: int) -> void:
	if _fill == null:
		_resolve_nodes()
	if _level_label:
		_level_label.text = "LV %d" % level
	if _fill == null:
		return

	var ratio: float = 0.0 if needed <= 0 else float(current) / float(needed)
	ratio = clampf(ratio, 0.0, 1.0)
	_fill.set_deferred("size", Vector2(BAR_INNER_WIDTH * ratio, BAR_HEIGHT))


func _apply_frame_style() -> void:
	if _bar_frame == null:
		return
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.1, 0.14, 0.18)
	frame.border_color = Color(0.75, 0.95, 1.0)
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(3)
	frame.content_margin_left = 3
	frame.content_margin_right = 3
	frame.content_margin_top = 3
	frame.content_margin_bottom = 3
	_bar_frame.add_theme_stylebox_override("panel", frame)
