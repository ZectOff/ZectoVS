class_name BlackHoleRestart
extends Node2D
## Pixel black hole — consumption sucks entities in; emergence spawns the player back out.

const GROW_DURATION := 0.6
const PULL_DURATION := 1.85
const COLLAPSE_DURATION := 0.22
const EMERGE_HOLD_DURATION := 0.35
const EMERGE_PLAYER_DURATION := 0.65
const EMERGE_SHRINK_DURATION := 0.55
const PIXEL_SIZE := 7.0
const PEAK_RADIUS := 220.0
const PULL_RADIUS := 128.0

var _radius: float = 8.0
var _spin: float = 0.0
var _orbit_bits: Array[Dictionary] = []


static func play_consumption(arena: Node2D, origin: Vector2, camera: Camera2D = null) -> void:
	if not is_instance_valid(arena):
		return
	var tree: SceneTree = arena.get_tree()
	var effect := _spawn_effect(arena, origin)
	if effect == null:
		return
	await tree.process_frame
	if not is_instance_valid(effect):
		return
	await effect._run_consumption(arena, camera)


static func play_emergence(arena: Node2D, origin: Vector2, player: Node2D, camera: Camera2D = null) -> void:
	if not is_instance_valid(arena) or not is_instance_valid(player):
		return
	var tree: SceneTree = arena.get_tree()
	var effect := _spawn_effect(arena, origin)
	if effect == null:
		return
	await tree.process_frame
	if not is_instance_valid(effect) or not is_instance_valid(player):
		return
	await effect._run_emergence(player, camera)


static func _spawn_effect(arena: Node2D, origin: Vector2) -> BlackHoleRestart:
	if not is_instance_valid(arena):
		return null

	var effect := BlackHoleRestart.new()
	var vfx: Node = arena.get_node_or_null("VFX")
	if vfx == null:
		for child: Node in arena.get_children():
			if child.is_in_group("vfx_container"):
				vfx = child
				break
	if vfx != null and is_instance_valid(vfx):
		vfx.add_child(effect)
	else:
		arena.add_child(effect)
	effect.global_position = origin
	return effect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 60
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_orbit_bits()


func _build_orbit_bits() -> void:
	_orbit_bits.clear()
	for i in 12:
		_orbit_bits.append({
			"angle": randf() * TAU,
			"dist": randf_range(0.45, 1.05),
			"speed": randf_range(2.4, 5.2) * (1.0 if randf() > 0.5 else -1.0),
			"size": randf_range(0.8, 1.4),
		})


func _run_consumption(arena: Node2D, camera: Camera2D = null) -> void:
	if not is_instance_valid(arena):
		return
	await get_tree().process_frame
	if not is_instance_valid(self):
		return

	_begin_cinematic(camera, Vector2.ONE)

	var targets := _gather_targets(arena)
	_freeze_targets(targets)

	var zoom_tween: Tween = null
	if camera and camera.has_method("play_consumption_zoom"):
		zoom_tween = camera.play_consumption_zoom(GROW_DURATION, PULL_DURATION, COLLAPSE_DURATION)

	var grow := create_tween()
	grow.tween_method(_set_radius, 8.0, PULL_RADIUS, GROW_DURATION).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	await grow.finished
	if not is_instance_valid(self):
		return

	var pull := create_tween().set_parallel(true)
	for node: Node2D in targets:
		if not is_instance_valid(node):
			continue
		var dist: float = node.global_position.distance_to(global_position)
		var duration: float = clampf(dist / 1050.0 + 0.3, 0.45, PULL_DURATION)
		pull.tween_property(node, "global_position", global_position, duration) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		pull.tween_property(node, "rotation", node.rotation + randf_range(2.5, 5.0) * PI, duration)
		pull.tween_property(node, "scale", Vector2.ZERO, duration) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await pull.finished
	if not is_instance_valid(self):
		return

	var collapse := create_tween()
	collapse.tween_method(_set_radius, PULL_RADIUS, 6.0, COLLAPSE_DURATION * 0.45)
	collapse.tween_method(_set_radius, 6.0, PEAK_RADIUS, COLLAPSE_DURATION * 0.55) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await collapse.finished
	if zoom_tween != null and zoom_tween.is_valid():
		await zoom_tween.finished
	if not is_instance_valid(self) or not is_instance_valid(arena):
		return

	await _screen_flash(arena)
	queue_free()


func _run_emergence(player: Node2D, camera: Camera2D = null) -> void:
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_instance_valid(player):
		return

	_radius = PEAK_RADIUS
	queue_redraw()
	_begin_cinematic(camera, Vector2(1.52, 1.52))
	_prepare_player_emergence(player)

	var zoom_out_duration: float = EMERGE_PLAYER_DURATION + EMERGE_SHRINK_DURATION + 0.2
	var zoom_tween: Tween = null
	if camera and camera.has_method("play_emergence_zoom_out"):
		zoom_tween = camera.play_emergence_zoom_out(zoom_out_duration, EMERGE_HOLD_DURATION)

	await get_tree().create_timer(EMERGE_HOLD_DURATION).timeout
	if not is_instance_valid(self) or not is_instance_valid(player):
		_end_cinematic(camera)
		_restore_player_emergence(player)
		queue_free()
		return

	var visual: Node2D = player.get_node_or_null("Visual") as Node2D
	if visual:
		visual.position.y = 22.0

	var action := create_tween().set_parallel(true)
	action.tween_property(player, "scale", Vector2.ONE, EMERGE_PLAYER_DURATION) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	action.tween_property(player, "modulate", Color(1.15, 1.1, 1.25, 1.0), 0.28)
	if visual:
		action.tween_property(visual, "position:y", 0.0, EMERGE_PLAYER_DURATION) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	action.tween_method(_set_radius, PEAK_RADIUS, 0.0, EMERGE_SHRINK_DURATION) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	action.tween_property(player, "modulate", Color.WHITE, EMERGE_SHRINK_DURATION)

	await action.finished
	if zoom_tween != null and zoom_tween.is_valid():
		await zoom_tween.finished
	if not is_instance_valid(player):
		_end_cinematic(camera)
		queue_free()
		return
	_restore_player_emergence(player)
	_end_cinematic(camera)
	queue_free()


func _begin_cinematic(camera: Camera2D, start_zoom: Vector2) -> void:
	if camera == null or not is_instance_valid(camera):
		return
	if camera.has_method("begin_cinematic_focus"):
		camera.begin_cinematic_focus(global_position, start_zoom)
	elif camera.has_method("set_follow_while_paused"):
		camera.set_follow_while_paused(true)
		camera.global_position = global_position.round()


func _end_cinematic(camera: Camera2D) -> void:
	if camera == null or not is_instance_valid(camera):
		return
	if camera.has_method("end_cinematic"):
		camera.end_cinematic()
	elif camera.has_method("set_follow_while_paused"):
		camera.set_follow_while_paused(false)


func _prepare_player_emergence(player: Node2D) -> void:
	player.global_position = global_position
	player.scale = Vector2.ZERO
	player.modulate = Color(1.4, 1.35, 1.5, 0.0)
	player.rotation = 0.0
	player.set_physics_process(false)
	if player is CharacterBody2D:
		(player as CharacterBody2D).velocity = Vector2.ZERO
	if player.has_method("prepare_black_hole_emergence"):
		player.prepare_black_hole_emergence()
	elif player.has_node("WeaponController"):
		player.get_node("WeaponController").set_process(false)


func _restore_player_emergence(player: Node2D) -> void:
	if not is_instance_valid(player):
		return
	player.scale = Vector2.ONE
	player.modulate = Color.WHITE
	if player.has_node("Visual"):
		var visual: Node2D = player.get_node("Visual") as Node2D
		if visual:
			visual.position.y = 0.0
	player.set_physics_process(true)
	if player.has_method("finish_black_hole_emergence"):
		player.finish_black_hole_emergence()
	elif player.has_node("WeaponController"):
		player.get_node("WeaponController").set_process(true)


func _gather_targets(arena: Node2D) -> Array[Node2D]:
	var result: Array[Node2D] = []
	if not is_instance_valid(arena):
		return result
	for node: Node in arena.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and node is Node2D and arena.is_ancestor_of(node):
			result.append(node)
	for node: Node in arena.get_tree().get_nodes_in_group("player"):
		if is_instance_valid(node) and node is Node2D and arena.is_ancestor_of(node):
			result.append(node)
	return result


func _freeze_targets(targets: Array[Node2D]) -> void:
	for node: Node2D in targets:
		if node is CharacterBody2D:
			var body := node as CharacterBody2D
			body.set_physics_process(false)
			body.velocity = Vector2.ZERO
		node.set_process(false)


func _set_radius(value: float) -> void:
	_radius = value
	queue_redraw()


func _process(delta: float) -> void:
	_spin += delta * 2.8
	for bit: Dictionary in _orbit_bits:
		bit["angle"] = float(bit["angle"]) + float(bit["speed"]) * delta
	queue_redraw()


func _draw() -> void:
	if _radius <= 0.5:
		return

	var ring_count: int = maxi(1, int(_radius / PIXEL_SIZE))
	for ring_idx in range(ring_count, 0, -1):
		var ring_radius: float = ring_idx * PIXEL_SIZE
		var norm: float = float(ring_idx) / float(ring_count)
		var color: Color = _color_for_ring(norm)
		var segments: int = maxi(10, int(ring_radius / PIXEL_SIZE) * 5)
		for seg in segments:
			var angle: float = _spin * (1.0 + norm * 1.6) + TAU * float(seg) / float(segments)
			var pos: Vector2 = Vector2(cos(angle), sin(angle)) * ring_radius
			pos = pos.snapped(Vector2(PIXEL_SIZE, PIXEL_SIZE))
			draw_rect(
				Rect2(pos - Vector2(PIXEL_SIZE * 0.5, PIXEL_SIZE * 0.5), Vector2(PIXEL_SIZE, PIXEL_SIZE)),
				color
			)

	draw_circle(Vector2.ZERO, PIXEL_SIZE * 2.2, Color(0.0, 0.0, 0.0, 1.0))

	for bit: Dictionary in _orbit_bits:
		var bit_radius: float = _radius * float(bit["dist"])
		var bit_pos: Vector2 = Vector2(
			cos(float(bit["angle"])),
			sin(float(bit["angle"]))
		) * bit_radius
		bit_pos = bit_pos.snapped(Vector2(PIXEL_SIZE, PIXEL_SIZE))
		var bit_size: float = PIXEL_SIZE * float(bit["size"])
		draw_rect(
			Rect2(bit_pos - Vector2(bit_size * 0.5, bit_size * 0.5), Vector2(bit_size, bit_size)),
			Color(0.95, 0.55, 1.0, 0.85)
		)


func _color_for_ring(norm: float) -> Color:
	if norm < 0.3:
		return Color(0.03, 0.0, 0.06, 1.0)
	if norm < 0.58:
		return Color(0.45, 0.08, 0.62, 0.95)
	return Color(0.92, 0.38, 1.0, 0.45 * (1.0 - norm))


func _screen_flash(arena: Node2D) -> void:
	var host: Node = arena.get_node_or_null("HUD")
	if host == null:
		host = arena

	var flash := ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.process_mode = Node.PROCESS_MODE_ALWAYS
	flash.color = Color(1.0, 1.0, 1.0, 0.0)
	host.add_child(flash)

	var tween := create_tween()
	tween.tween_property(flash, "color", Color(1.0, 1.0, 1.0, 1.0), 0.08)
	tween.tween_property(flash, "color", Color(1.0, 1.0, 1.0, 0.0), 0.72) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished
	flash.queue_free()
