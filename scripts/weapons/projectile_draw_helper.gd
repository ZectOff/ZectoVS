class_name ProjectileDrawHelper
extends RefCounted

const HEAD_OFFSET := Vector2(5, 0)

const TENDRILS: Array[Vector3] = [
	Vector3(-2.45, 0.95, 0.38),
	Vector3(-1.85, 1.05, 0.42),
	Vector3(-1.25, 0.9, 0.36),
	Vector3(-0.65, 0.88, 0.34),
	Vector3(-0.05, 0.82, 0.32),
	Vector3(0.55, 0.9, 0.36),
	Vector3(1.15, 0.95, 0.4),
	Vector3(1.75, 0.88, 0.38),
	Vector3(2.35, 0.78, 0.34),
	Vector3(-2.0, 0.62, 0.28),
	Vector3(2.0, 0.62, 0.28),
	Vector3(-1.35, 0.52, 0.24),
	Vector3(1.35, 0.52, 0.24),
	Vector3(2.75, 0.55, 0.22),
	Vector3(-2.75, 0.55, 0.22),
]


static func draw_bolt(item: CanvasItem, anim_time: float, is_ricochet: bool) -> void:
	var colors := _palette(is_ricochet)
	_draw_tail(item, anim_time, colors)
	_draw_core(item, colors)
	_draw_flame_tendrils(item, anim_time, colors)


static func _palette(is_ricochet: bool) -> Dictionary:
	if is_ricochet:
		return {
			"glow_outer": Color(0.95, 0.72, 0.08, 0.32),
			"glow_mid": Color(1.0, 0.86, 0.12, 0.58),
			"core": Color(1.0, 0.94, 0.35, 0.85),
			"hot": Color(1.0, 1.0, 0.82, 0.94),
			"spark": Color(1.0, 1.0, 0.95, 0.98),
			"tail_deep": Color(0.82, 0.55, 0.05, 0.22),
			"tail_mid": Color(0.95, 0.68, 0.08, 0.3),
			"tail_near": Color(1.0, 0.78, 0.12, 0.38),
			"streak": Color(1.0, 0.82, 0.18, 1.0),
			"streak_soft": Color(1.0, 0.9, 0.42, 1.0),
			"streak_bright": Color(1.0, 0.96, 0.62, 1.0),
			"plume": Color(0.92, 0.62, 0.08, 0.18),
			"tendril_outer": Color(1.0, 0.78, 0.12, 1.0),
			"tendril_inner": Color(1.0, 0.94, 0.55, 1.0),
			"tendril_lick": Color(1.0, 0.88, 0.28, 1.0),
			"tendril_tip": Color(1.0, 0.98, 0.72, 1.0),
		}
	return {
		"glow_outer": Color(0.12, 0.35, 0.9, 0.28),
		"glow_mid": Color(0.25, 0.55, 1.0, 0.55),
		"core": Color(0.45, 0.75, 1.0, 0.82),
		"hot": Color(0.82, 0.92, 1.0, 0.92),
		"spark": Color(1.0, 1.0, 1.0, 0.98),
		"tail_deep": Color(0.14, 0.38, 0.92, 0.18),
		"tail_mid": Color(0.16, 0.42, 0.96, 0.26),
		"tail_near": Color(0.18, 0.48, 1.0, 0.34),
		"streak": Color(0.32, 0.66, 1.0, 1.0),
		"streak_soft": Color(0.45, 0.76, 1.0, 1.0),
		"streak_bright": Color(0.58, 0.84, 1.0, 1.0),
		"plume": Color(0.22, 0.52, 1.0, 0.16),
		"tendril_outer": Color(0.35, 0.66, 1.0, 1.0),
		"tendril_inner": Color(0.78, 0.9, 1.0, 1.0),
		"tendril_lick": Color(0.55, 0.8, 1.0, 1.0),
		"tendril_tip": Color(0.9, 0.96, 1.0, 1.0),
	}


static func _draw_flame_tendrils(item: CanvasItem, t: float, colors: Dictionary) -> void:
	var head := HEAD_OFFSET
	for i in TENDRILS.size():
		var base_angle: float = TENDRILS[i].x
		var length_scale: float = TENDRILS[i].y
		var fork_spread: float = TENDRILS[i].z
		var flicker := sin(t * 17.0 + float(i) * 1.07) * 0.14
		var pulse := sin(t * 13.0 + float(i) * 0.8) * 0.4
		var angle := base_angle + flicker
		var edge_radius := 6.8 + pulse
		var length := 2.2 + length_scale * 3.4
		var start := head + Vector2.from_angle(angle) * edge_radius
		var tip := head + Vector2.from_angle(angle + flicker * 0.2) * (edge_radius + length)
		var alpha := 0.5 + length_scale * 0.22
		var outer := Color(colors.tendril_outer.r, colors.tendril_outer.g, colors.tendril_outer.b, alpha)
		var inner := Color(colors.tendril_inner.r, colors.tendril_inner.g, colors.tendril_inner.b, alpha * 0.62)
		item.draw_line(start, tip, outer, 2.6)
		item.draw_line(start, tip, inner, 1.3)

		var fork_len := length * (0.42 + fork_spread * 0.18)
		var fork_a := angle + fork_spread + flicker * 0.15
		var fork_b := angle - fork_spread + flicker * 0.12
		var fork_start := tip.lerp(start, 0.35)
		var fork_tip_a := fork_start + Vector2.from_angle(fork_a) * fork_len
		var fork_tip_b := fork_start + Vector2.from_angle(fork_b) * fork_len
		item.draw_line(fork_start, fork_tip_a, outer, 1.8)
		item.draw_line(fork_start, fork_tip_b, outer, 1.8)
		item.draw_line(fork_start, fork_tip_a, inner, 0.9)
		item.draw_line(fork_start, fork_tip_b, inner, 0.9)

		var lick := PackedVector2Array([
			tip,
			fork_tip_a,
			tip + Vector2.from_angle(angle) * 1.2,
			fork_tip_b,
		])
		item.draw_colored_polygon(
			lick,
			Color(colors.tendril_lick.r, colors.tendril_lick.g, colors.tendril_lick.b, alpha * 0.28)
		)
		item.draw_circle(
			tip,
			1.2 + length_scale * 0.35,
			Color(colors.tendril_tip.r, colors.tendril_tip.g, colors.tendril_tip.b, alpha * 0.5)
		)


static func _draw_core(item: CanvasItem, colors: Dictionary) -> void:
	var head := HEAD_OFFSET
	item.draw_circle(head, 10.0, colors.glow_outer)
	item.draw_circle(head, 7.5, colors.glow_mid)
	item.draw_circle(head, 5.5, colors.core)
	item.draw_circle(head + Vector2(1.5, -0.5), 3.2, colors.hot)
	item.draw_circle(head + Vector2(2.0, -0.5), 1.4, colors.spark)


static func _draw_tail(item: CanvasItem, t: float, colors: Dictionary) -> void:
	var head := HEAD_OFFSET
	item.draw_circle(head + Vector2(-1.5, 0.0), 7.2, colors.tail_near)
	item.draw_circle(head + Vector2(-5.0, 0.0), 5.8, colors.tail_mid)
	item.draw_circle(head + Vector2(-8.5, 0.0), 4.6, colors.tail_deep)

	var streak_count := 6
	for i in streak_count:
		var wave := sin(t * 14.0 + float(i) * 1.25) * (1.4 + float(i) * 0.22)
		var start_x := head.x - 4.0 - float(i) * 2.0
		var end_x := start_x - (10.0 + float(i) * 3.2)
		var width := maxf(2.4, 6.2 - float(i) * 0.55)
		var alpha := maxf(0.18, 0.68 - float(i) * 0.08)
		var col := Color(colors.streak.r, colors.streak.g, colors.streak.b, alpha)
		item.draw_line(Vector2(start_x, wave), Vector2(end_x, wave * 0.5), col, width)

		var upper_y := wave - (2.0 + float(i) * 0.35)
		var lower_y := wave + (2.0 + float(i) * 0.35)
		item.draw_line(
			Vector2(start_x - 1.0, upper_y),
			Vector2(end_x + 1.5, upper_y * 0.55),
			Color(colors.streak_soft.r, colors.streak_soft.g, colors.streak_soft.b, alpha * 0.72),
			maxf(2.0, width * 0.72)
		)
		item.draw_line(
			Vector2(start_x - 1.0, lower_y),
			Vector2(end_x + 1.5, lower_y * 0.55),
			Color(colors.streak_soft.r, colors.streak_soft.g, colors.streak_soft.b, alpha * 0.72),
			maxf(2.0, width * 0.72)
		)

		if i < 4:
			var mid_alpha := alpha * 0.42
			item.draw_line(
				Vector2(start_x - 2.0, wave * 0.35),
				Vector2(end_x + 2.0, wave * 0.25),
				Color(colors.streak_bright.r, colors.streak_bright.g, colors.streak_bright.b, mid_alpha),
				maxf(1.8, width * 0.45)
			)

	var plume_wave := sin(t * 10.0) * 0.8
	var plume := PackedVector2Array([
		head + Vector2(1.5, -6.0),
		head + Vector2(-3.0, -5.2),
		head + Vector2(-10.0, -3.2 + plume_wave),
		head + Vector2(-22.0, -1.0 + plume_wave * 0.5),
		head + Vector2(-28.0, plume_wave * 0.3),
		head + Vector2(-22.0, 1.0 - plume_wave * 0.5),
		head + Vector2(-10.0, 3.2 - plume_wave),
		head + Vector2(-3.0, 5.2),
		head + Vector2(1.5, 6.0),
	])
	item.draw_colored_polygon(plume, colors.plume)
