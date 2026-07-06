class_name SpawnSystem
extends Node2D
## Spawns enemies in waves during a survivor run.

@export var spawn_radius: float = 520.0
@export var max_enemies_alive: int = 65
@export var offscreen_spawn_margin: float = 140.0

const FIELD_TIER_CAP_THRESHOLD := 10

var _enemy_scene: PackedScene = preload("res://scenes/enemies/enemy.tscn")
var _wave_data: WaveData = null
var _wave_number: int = 0
var _spawn_timer: float = 0.0
var _active: bool = false
var _player: Node2D = null
var _spawn_per_tick: int = 1


func start(player: Node2D, wave: WaveData) -> void:
	_player = player
	_wave_data = wave
	_wave_number = wave.wave_number
	_spawn_timer = 0.0
	_active = true
	EventBus.wave_started.emit(_wave_number)
	_spawn_initial_horde()


func stop() -> void:
	_active = false
	EventBus.wave_completed.emit(_wave_number)


func apply_difficulty(settings: Dictionary) -> void:
	if settings.has("spawn_interval") and _wave_data:
		_wave_data.spawn_interval = settings["spawn_interval"]
	if settings.has("max_alive"):
		max_enemies_alive = settings["max_alive"]
	if settings.has("spawn_count"):
		_spawn_per_tick = settings["spawn_count"]


func _process(delta: float) -> void:
	if GameManager.is_run_paused():
		return
	if not _active or _wave_data == null or _player == null:
		return

	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return

	var alive := get_tree().get_nodes_in_group("enemies").size()
	if alive >= max_enemies_alive:
		return

	_spawn_timer = _wave_data.spawn_interval
	for _i in _spawn_per_tick:
		if get_tree().get_nodes_in_group("enemies").size() >= max_enemies_alive:
			break
		_spawn_enemy()


func _spawn_enemy() -> void:
	if _wave_data.enemies.is_empty():
		return

	var data: EnemyData = _wave_data.enemies.pick_random()
	var rarity: EnemyRarity.Tier = _roll_rarity()
	var enemy: CharacterBody2D = _enemy_scene.instantiate()
	var spawn_pos := _get_spawn_position()
	var rarity_scale: float = EnemyRarity.get_visual_scale(rarity)
	enemy.global_position = ArenaConfig.clamp_position(
		spawn_pos,
		Vector2(28.0, 28.0) * rarity_scale
	)
	get_parent().add_child(enemy)
	if enemy.has_method("setup"):
		enemy.setup(data, rarity)


func _roll_rarity() -> EnemyRarity.Tier:
	if _is_post_boss_phase():
		return EnemyRarity.Tier.LEGENDARY
	return EnemyRarity.roll_for_kills(_get_kill_count(), _get_field_spawn_tier_cap())


func _get_field_spawn_tier_cap() -> EnemyRarity.Tier:
	for tier: EnemyRarity.Tier in [
		EnemyRarity.Tier.COMMON,
		EnemyRarity.Tier.UNCOMMON,
		EnemyRarity.Tier.RARE,
		EnemyRarity.Tier.EPIC,
	]:
		if _count_alive_tier(tier) >= FIELD_TIER_CAP_THRESHOLD:
			return mini(tier + 1, EnemyRarity.Tier.LEGENDARY)
	return EnemyRarity.Tier.LEGENDARY


func _count_alive_tier(tier: EnemyRarity.Tier) -> int:
	var count := 0
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		if node.has_method("get_rarity") and node.get_rarity() == tier:
			count += 1
	return count


func _is_post_boss_phase() -> bool:
	var diff: Node = get_parent().get_node_or_null("DifficultySystem")
	if diff and "post_boss_phase" in diff:
		return diff.post_boss_phase
	return false


func _get_kill_count() -> int:
	var diff: Node = get_parent().get_node_or_null("DifficultySystem")
	if diff and "kill_count" in diff:
		return diff.kill_count
	return 0


func _spawn_initial_horde() -> void:
	var initial_count: int = mini(10, max_enemies_alive)
	for _i in initial_count:
		_spawn_enemy()


func _get_spawn_position() -> Vector2:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null or _player == null:
		return _fallback_spawn_position()

	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var half := viewport_size * 0.5
	var cam_pos: Vector2 = camera.global_position
	var min_dist: float = maxf(half.x, half.y) + offscreen_spawn_margin + randf_range(60.0, 220.0)

	if randf() < 0.65:
		var angle := randf() * TAU
		return cam_pos + Vector2.RIGHT.rotated(angle) * min_dist

	var angle := randf() * TAU
	var dist: float = randf_range(spawn_radius + 120.0, spawn_radius + 520.0)
	return _player.global_position + Vector2.RIGHT.rotated(angle) * dist


func _fallback_spawn_position() -> Vector2:
	var angle := randf() * TAU
	var offset := Vector2.RIGHT.rotated(angle) * spawn_radius
	return _player.global_position + offset
