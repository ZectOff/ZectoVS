extends Node2D
## World-space HP bar displayed above bosses.

const BAR_WIDTH := 96.0
const BAR_HEIGHT := 8.0

var _ratio: float = 1.0
var _fill_color: Color = Color(0.3, 0.88, 0.42, 1.0)


func _ready() -> void:
	z_index = 30
	position = Vector2(0.0, -128.0)


func update_hp(current: int, maximum: int) -> void:
	_ratio = 0.0 if maximum <= 0 else float(current) / float(maximum)
	_ratio = clampf(_ratio, 0.0, 1.0)
	if _ratio > 0.55:
		_fill_color = Color(0.3, 0.88, 0.42, 1.0)
	elif _ratio > 0.25:
		_fill_color = Color(0.95, 0.75, 0.2, 1.0)
	else:
		_fill_color = Color(0.92, 0.28, 0.35, 1.0)
	queue_redraw()


func _draw() -> void:
	var origin := Vector2(-BAR_WIDTH * 0.5, 0.0)
	draw_rect(
		Rect2(origin - Vector2(2.0, 2.0), Vector2(BAR_WIDTH + 4.0, BAR_HEIGHT + 4.0)),
		Color(0.95, 0.82, 0.25, 0.95)
	)
	draw_rect(Rect2(origin, Vector2(BAR_WIDTH, BAR_HEIGHT)), Color(0.12, 0.1, 0.14, 0.95))
	draw_rect(Rect2(origin, Vector2(BAR_WIDTH * _ratio, BAR_HEIGHT)), _fill_color)
