extends Area2D
## Large boss crystal — grants 1000 XP on pickup.

const XP_AMOUNT := 1000
const COLLECT_SPEED_BASE := 1600.0
const COLLECT_SPEED_PER_DIST := 6.0
const PICKUP_SNAP_DISTANCE := 36.0
const BASE_SCALE := Vector2(3.2, 3.2)

var _collecting: bool = false
var _sprite: Sprite2D
var _bob_tween: Tween
var _player_ref: Node2D = null
var _collect_time: float = 0.0
var _trail: Line2D = null
var _particles: CPUParticles2D = null


func _ready() -> void:
	add_to_group("xp_orbs")
	_sprite = $Sprite2D
	z_index = 22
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

	if _bob_tween:
		_bob_tween.kill()
	_sprite.scale = BASE_SCALE

	_trail = _create_trail_line()
	_particles = _create_trail_particles()


func _update_collect(delta: float) -> void:
	_collect_time += delta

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
	_update_particles(move_dir)


func _create_trail_line() -> Line2D:
	var vfx: Node = _get_vfx_container()
	var line := Line2D.new()
	line.width = 28.0
	line.default_color = Color(1.0, 1.0, 1.0, 0.95)
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.z_index = 52

	var gradient := Gradient.new()
	gradient.add_point(0.0, Color(0.7, 0.85, 1.0, 0.0))
	gradient.add_point(0.5, Color(0.9, 0.95, 1.0, 0.55))
	gradient.add_point(1.0, Color(1.0, 1.0, 1.0, 1.0))
	line.gradient = gradient

	vfx.add_child(line)
	return line


func _create_trail_particles() -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.emitting = true
	particles.amount = 56
	particles.lifetime = 0.4
	particles.direction = Vector2.LEFT
	particles.spread = 24.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = 80.0
	particles.initial_velocity_max = 200.0
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 6.0
	particles.color = Color(0.95, 0.98, 1.0, 0.9)
	particles.z_index = 53
	add_child(particles)
	return particles


func _update_particles(move_dir: Vector2) -> void:
	if _particles == null:
		return
	if move_dir.length_squared() > 0.001:
		_particles.direction = -move_dir.normalized()


func _get_vfx_container() -> Node:
	var vfx: Node = get_tree().get_first_node_in_group("vfx_container")
	if vfx:
		return vfx
	return get_tree().get_first_node_in_group("pickups_container")


func _start_idle_bob() -> void:
	_bob_tween = create_tween()
	_bob_tween.set_loops()
	_bob_tween.tween_property(_sprite, "scale", BASE_SCALE * 1.12, 0.55)
	_bob_tween.tween_property(_sprite, "scale", BASE_SCALE, 0.55)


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
	EventBus.xp_orb_collected.emit(self, XP_AMOUNT)
	queue_free()
