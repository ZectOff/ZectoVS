class_name LevelUpLightning
extends Node2D
## Lightning strike VFX when the player levels up.

const STRIKE_HEIGHT := 420.0
const FADE_DURATION := 0.35

var _bolt: Line2D
var _glow: Line2D
var _flash: FlashCircle


class FlashCircle extends Node2D:
	var flash_color := Color(0.9, 0.95, 1.0, 0.55)

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 62.0, flash_color)
		draw_arc(Vector2.ZERO, 68.0, 0.0, TAU, 36, Color(0.75, 0.88, 1.0, flash_color.a * 0.7), 3.0)


func _ready() -> void:
	z_index = 60
	_bolt = Line2D.new()
	_bolt.width = 5.0
	_bolt.default_color = Color(0.75, 0.9, 1.0, 1.0)
	_bolt.joint_mode = Line2D.LINE_JOINT_ROUND
	_bolt.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_bolt.end_cap_mode = Line2D.LINE_CAP_ROUND
	_bolt.antialiased = true
	add_child(_bolt)

	_glow = Line2D.new()
	_glow.width = 14.0
	_glow.default_color = Color(0.45, 0.7, 1.0, 0.45)
	_glow.joint_mode = Line2D.LINE_JOINT_ROUND
	_glow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_glow.end_cap_mode = Line2D.LINE_CAP_ROUND
	_glow.antialiased = true
	add_child(_glow)
	move_child(_glow, 0)

	_flash = FlashCircle.new()
	add_child(_flash)


static func play(player: Node2D) -> void:
	if not is_instance_valid(player):
		return
	var tree: SceneTree = player.get_tree()
	if tree == null:
		return
	var vfx: Node = tree.get_first_node_in_group("vfx_container")
	if vfx == null:
		return
	var bolt: LevelUpLightning = LevelUpLightning.new()
	vfx.add_child(bolt)
	bolt.strike_player(player)


func strike_player(player: Node2D) -> void:
	global_position = player.global_position
	_build_bolt_points()
	_flash_player(player)
	_play_flash()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_DURATION)
	tween.finished.connect(queue_free)


func _build_bolt_points() -> void:
	var top := Vector2(randf_range(-18.0, 18.0), -STRIKE_HEIGHT)
	var bottom := Vector2(randf_range(-8.0, 8.0), 0.0)
	var points: PackedVector2Array = PackedVector2Array([top])
	var segments := 9
	for i in range(1, segments):
		var t: float = float(i) / float(segments)
		var base: Vector2 = top.lerp(bottom, t)
		var jitter := Vector2(randf_range(-28.0, 28.0), randf_range(-12.0, 12.0))
		if i == segments - 1:
			jitter = Vector2.ZERO
		points.append(base + jitter)
	points.append(bottom)
	_bolt.points = points
	_glow.points = points


func _flash_player(player: Node2D) -> void:
	var visual: Node2D = player.get_node_or_null("Visual") as Node2D
	if visual == null:
		return
	var tween := visual.create_tween()
	tween.tween_property(visual, "modulate", Color(1.6, 1.8, 2.2), 0.05)
	tween.tween_property(visual, "modulate", Color.WHITE, 0.25)


func _play_flash() -> void:
	_flash.flash_color = Color(0.9, 0.95, 1.0, 0.55)
	_flash.queue_redraw()
	var tween := create_tween()
	tween.tween_method(_set_flash_alpha, 0.55, 0.0, 0.22)
	tween.tween_callback(_flash.queue_redraw)


func _set_flash_alpha(alpha: float) -> void:
	_flash.flash_color.a = alpha
	_flash.queue_redraw()
