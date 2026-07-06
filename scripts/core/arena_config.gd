class_name ArenaConfig
extends RefCounted
## Shared arena dimensions for run scenes.

const WIDTH := 4800.0
const HEIGHT := 4800.0
const MARGIN := 48.0
const HUD_INSET := 16.0
const HUD_OFFSET := MARGIN + HUD_INSET

const CENTER := Vector2(WIDTH * 0.5, HEIGHT * 0.5)


static func clamp_position(pos: Vector2, half_size: Vector2 = Vector2.ZERO) -> Vector2:
	return Vector2(
		clampf(pos.x, MARGIN + half_size.x, WIDTH - MARGIN - half_size.x),
		clampf(pos.y, MARGIN + half_size.y, HEIGHT - MARGIN - half_size.y)
	)


static func is_inside(pos: Vector2) -> bool:
	return pos.x >= MARGIN and pos.x <= WIDTH - MARGIN \
		and pos.y >= MARGIN and pos.y <= HEIGHT - MARGIN


static func get_border_points() -> PackedVector2Array:
	var m := MARGIN
	return PackedVector2Array([
		Vector2(m, m),
		Vector2(WIDTH - m, m),
		Vector2(WIDTH - m, HEIGHT - m),
		Vector2(m, HEIGHT - m),
		Vector2(m, m),
	])
