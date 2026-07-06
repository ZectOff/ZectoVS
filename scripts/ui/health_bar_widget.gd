extends Control
## HP bar: heart icon + green fill in white frame.

@onready var _fill: ColorRect = $HBox/BarFrame/Margin/Track/Fill
@onready var _track: Control = $HBox/BarFrame/Margin/Track
@onready var _bar_frame: PanelContainer = $HBox/BarFrame
@onready var _hp_label: Label = $HBox/HpLabel

const BAR_WIDTH := 120.0
const BAR_HEIGHT := 14.0


func _ready() -> void:
	_apply_frame_style()
	custom_minimum_size = Vector2(170, 28)
	_track.custom_minimum_size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	set_health(100, 100)


func set_health(current: int, maximum: int) -> void:
	var ratio: float = 0.0 if maximum <= 0 else float(current) / float(maximum)
	ratio = clampf(ratio, 0.0, 1.0)
	var fill_width: float = maxf(2.0, BAR_WIDTH * ratio)
	_fill.size = Vector2(fill_width, BAR_HEIGHT)
	_fill.visible = ratio > 0.0
	if _hp_label:
		_hp_label.text = "%d" % current
	if ratio > 0.55:
		_fill.color = Color(0.28, 0.82, 0.38)
	elif ratio > 0.25:
		_fill.color = Color(0.95, 0.75, 0.2)
	else:
		_fill.color = Color(0.9, 0.28, 0.28)


func _apply_frame_style() -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.12, 0.12, 0.18)
	frame.border_color = Color(0.95, 0.95, 1.0)
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(3)
	frame.content_margin_left = 3
	frame.content_margin_right = 3
	frame.content_margin_top = 3
	frame.content_margin_bottom = 3
	_bar_frame.add_theme_stylebox_override("panel", frame)
