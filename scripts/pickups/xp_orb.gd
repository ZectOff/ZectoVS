extends Area2D
## XP orb — comet pickup with rarity-colored trail, particles and ghosts.

const COLLECT_SPEED_BASE := 1400.0
const COLLECT_SPEED_PER_DIST := 5.5
const PICKUP_SNAP_DISTANCE := 32.0
const TRAIL_LENGTH := 24
const BASE_SCALE := Vector2(1.5, 1.5)
const GHOST_INTERVAL := 0.03

@export var xp_value: int = 1

var _collecting: bool = false
var _sprite: Sprite2D
var _bob_tween: Tween
var _player_ref: Node2D = null
var _collect_time: float = 0.0
var _ghost_timer: float = 0.0
var _scale_mult: float = 1.0
var _trail: Line2D = null
var _particles: CPUParticles2D = null
var _trail_points: Array[Vector2] = []
var _visual_tier: int = -1


func setup_from_enemy(tier: EnemyRarity.Tier, amount: int) -> void:
	_visual_tier = tier
	xp_value = maxi(1, amount)
	_apply_rarity_visual()


func set_xp_value(amount: int) -> void:
	xp_value = maxi(1, amount)
	_apply_rarity_visual()


func _apply_rarity_visual() -> void:
	if _sprite == null:
		_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if _sprite == null:
		return
	var colors: Dictionary = _get_rarity_colors()
	_sprite.modulate = colors.get("orb", Color.WHITE)
	_scale_mult = colors.get("scale_mult", 1.0)
	_sprite.scale = BASE_SCALE * _scale_mult


func _get_rarity_colors() -> Dictionary:
	if _visual_tier >= 0:
		return _colors_for_tier(_visual_tier)
	return _colors_for_xp_value(xp_value)


func _colors_for_tier(tier: int) -> Dictionary:
	match tier:
		EnemyRarity.Tier.UNCOMMON:
			return _colors_for_xp_value(2)
		EnemyRarity.Tier.RARE:
			return _colors_for_xp_value(5)
		EnemyRarity.Tier.EPIC:
			return _colors_for_xp_value(10)
		EnemyRarity.Tier.LEGENDARY:
			return _colors_for_xp_value(25)
		_:
			return _colors_for_xp_value(1)


func _colors_for_xp_value(value: int) -> Dictionary:
	match value:
		1:
			return {
				"orb": Color(0.55, 1.0, 0.65),
				"bright": Color(0.45, 1.0, 0.55, 1.0),
				"mid": Color(0.2, 0.75, 0.35, 0.6),
				"dim": Color(0.05, 0.35, 0.15, 0.0),
				"ghost": Color(0.35, 0.95, 0.5, 0.55),
				"scale_mult": 1.0,
			}
		2:
			return {
				"orb": Color(0.55, 0.8, 1.0),
				"bright": Color(0.4, 0.75, 1.0, 1.0),
				"mid": Color(0.15, 0.5, 0.9, 0.6),
				"dim": Color(0.05, 0.2, 0.45, 0.0),
				"ghost": Color(0.35, 0.7, 1.0, 0.55),
				"scale_mult": 1.1,
			}
		5:
			return {
				"orb": Color(0.8, 0.55, 1.0),
				"bright": Color(0.75, 0.45, 1.0, 1.0),
				"mid": Color(0.5, 0.25, 0.85, 0.6),
				"dim": Color(0.25, 0.1, 0.45, 0.0),
				"ghost": Color(0.7, 0.45, 1.0, 0.55),
				"scale_mult": 1.2,
			}
		10:
			return {
				"orb": Color(1.0, 0.9, 0.35),
				"bright": Color(1.0, 0.88, 0.25, 1.0),
				"mid": Color(0.85, 0.65, 0.1, 0.6),
				"dim": Color(0.45, 0.35, 0.0, 0.0),
				"ghost": Color(1.0, 0.85, 0.3, 0.55),
				"scale_mult": 1.35,
			}
		_:
			return {
				"orb": Color(1.0, 0.45, 0.45),
				"bright": Color(1.0, 0.35, 0.35, 1.0),
				"mid": Color(0.85, 0.15, 0.15, 0.6),
				"dim": Color(0.4, 0.05, 0.05, 0.0),
				"ghost": Color(1.0, 0.35, 0.35, 0.55),
				"scale_mult": 1.55,
			}


func _ready() -> void:
	add_to_group("xp_orbs")
	_sprite = $Sprite2D
	_apply_rarity_visual()
	z_index = 20
	_start_idle_bob()


func _physics_process(delta: float) -> void:
	if GameManager.is_run_paused():
		return
	if _collecting:
		_update_collect(delta)
		return

	var player := _get_player()
	if player == null:
		return

	var pickup_range: float = 140.0
	if player.has_method("get_pickup_range"):
		pickup_range = player.get_pickup_range()

	if global_position.distance_to(player.global_position) <= pickup_range:
		_begin_collect(player)


func _begin_collect(player: Node2D) -> void:
	if _collecting:
		return
	_collecting = true
	_player_ref = player
	_collect_time = 0.0
	_ghost_timer = 0.0

	if _bob_tween:
		_bob_tween.kill()
	_sprite.scale = BASE_SCALE * _scale_mult

	_trail = _create_trail_line()
	_particles = _create_trail_particles()
	_trail_points.clear()
	_add_trail_point(global_position)
	_spawn_ghost()


func _update_collect(delta: float) -> void:
	_collect_time += delta
	_ghost_timer += delta

	if not is_instance_valid(_player_ref):
		_finish_collect()
		return

	var target_pos: Vector2 = _player_ref.global_position
	var distance: float = global_position.distance_to(target_pos)
	if distance <= PICKUP_SNAP_DISTANCE:
		global_position = target_pos
		_finish_collect()
		return

	var move_dir: Vector2 = global_position.direction_to(target_pos)
	var speed: float = maxf(COLLECT_SPEED_BASE, distance * COLLECT_SPEED_PER_DIST)
	global_position = global_position.move_toward(target_pos, speed * delta)
	_add_trail_point(global_position)
	_update_particles(move_dir)

	if _ghost_timer >= GHOST_INTERVAL:
		_ghost_timer = 0.0
		_spawn_ghost()


func _create_trail_line() -> Line2D:
	var colors: Dictionary = _get_rarity_colors()
	var vfx: Node = _get_vfx_container()
	var line := Line2D.new()
	line.width = 22.0
	line.default_color = colors.get("bright", Color.WHITE)
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.antialiased = true
	line.z_index = 50

	var width_curve := Curve.new()
	width_curve.add_point(Vector2(0.0, 0.05))
	width_curve.add_point(Vector2(0.6, 0.45))
	width_curve.add_point(Vector2(1.0, 1.0))
	line.width_curve = width_curve

	var gradient := Gradient.new()
	gradient.add_point(0.0, colors.get("dim", Color(0, 0, 0, 0)))
	gradient.add_point(0.5, colors.get("mid", Color(1, 1, 1, 0.5)))
	gradient.add_point(1.0, colors.get("bright", Color(1, 1, 1, 1)))
	line.gradient = gradient

	vfx.add_child(line)
	return line


func _create_trail_particles() -> CPUParticles2D:
	var colors: Dictionary = _get_rarity_colors()
	var particles := CPUParticles2D.new()
	particles.emitting = true
	particles.amount = 48
	particles.lifetime = 0.35
	particles.one_shot = false
	particles.explosiveness = 0.0
	particles.direction = Vector2.LEFT
	particles.spread = 28.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = 60.0
	particles.initial_velocity_max = 160.0
	particles.scale_amount_min = 2.5
	particles.scale_amount_max = 5.0
	particles.color = colors.get("bright", Color.WHITE)
	particles.z_index = 51
	add_child(particles)
	return particles


func _update_particles(move_dir: Vector2) -> void:
	if _particles == null:
		return
	if move_dir.length_squared() > 0.001:
		_particles.direction = -move_dir.normalized()
	_particles.position = Vector2.ZERO


func _add_trail_point(world_pos: Vector2) -> void:
	if _trail == null:
		return
	_trail_points.append(world_pos)
	while _trail_points.size() > TRAIL_LENGTH:
		_trail_points.pop_front()
	_trail.points = PackedVector2Array(_trail_points)


func _spawn_ghost() -> void:
	var colors: Dictionary = _get_rarity_colors()
	var vfx: Node = _get_vfx_container()
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.texture
	ghost.global_position = global_position
	ghost.scale = BASE_SCALE * _scale_mult * 0.85
	ghost.modulate = colors.get("ghost", Color(1, 1, 1, 0.5))
	ghost.z_index = 49
	vfx.add_child(ghost)

	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tween.parallel().tween_property(ghost, "scale", ghost.scale * 0.5, 0.22)
	tween.tween_callback(ghost.queue_free)


func _get_vfx_container() -> Node:
	var vfx: Node = get_tree().get_first_node_in_group("vfx_container")
	if vfx:
		return vfx
	return get_tree().get_first_node_in_group("pickups_container")


func _start_idle_bob() -> void:
	_bob_tween = create_tween()
	_bob_tween.set_loops()
	var bob_peak: Vector2 = BASE_SCALE * _scale_mult * 1.1
	_bob_tween.tween_property(_sprite, "scale", bob_peak, 0.45)
	_bob_tween.tween_property(_sprite, "scale", BASE_SCALE * _scale_mult, 0.45)


func _get_player() -> Node2D:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	return players[0] as Node2D


func _finish_collect() -> void:
	if _trail and is_instance_valid(_trail):
		_trail.queue_free()
	if _particles and is_instance_valid(_particles):
		_particles.emitting = false
		_particles.queue_free()
	_trail = null
	_particles = null
	_collect()


func _collect() -> void:
	EventBus.xp_orb_collected.emit(self, xp_value)
	queue_free()
