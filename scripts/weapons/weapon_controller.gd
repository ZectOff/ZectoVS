extends Node2D
## Auto-targeting weapon with chaotic volleys and homing projectiles.

@export var weapon: WeaponData
@export var attack_range: float = 700.0

const CHAOTIC_SPREAD_DEG := 35.0
const PROJECTILE_POOL_WARM := 32
const ENEMY_SCAN_INTERVAL := 0.12

var _cooldown: float = 0.0
var _projectile_bank: float = 0.0
var _projectile_pool: Array[Area2D] = []
var _enemy_scan_timer: float = 0.0
var _has_enemy_in_range: bool = false

@onready var _projectile_scene: PackedScene = preload("res://scenes/weapons/projectile.tscn")
@onready var _fireball_scene: PackedScene = preload("res://scenes/weapons/fireball_projectile.tscn")

var _use_fireballs: bool = false


func _ready() -> void:
	_reset_weapon_stats()
	_cooldown = weapon.get_attack_interval() * 0.5
	_warm_projectile_pool()
	call_deferred("_notify_stats_changed")


func _warm_projectile_pool() -> void:
	for _i in PROJECTILE_POOL_WARM:
		var projectile: Area2D = _projectile_scene.instantiate() as Area2D
		projectile.add_to_group("pooled_projectiles")
		projectile.visible = false
		projectile.set_physics_process(false)
		_projectile_pool.append(projectile)


func _reset_weapon_stats() -> void:
	weapon = WeaponData.create_blood_bolt()
	_use_fireballs = false
	_projectile_bank = 0.0
	_cooldown = 0.0


func _notify_stats_changed() -> void:
	EventBus.player_stats_changed.emit()


func _process(delta: float) -> void:
	if GameManager.is_run_paused():
		return
	_cooldown -= delta
	_enemy_scan_timer -= delta
	if _enemy_scan_timer <= 0.0:
		_enemy_scan_timer = ENEMY_SCAN_INTERVAL
		_has_enemy_in_range = _scan_has_enemy_in_range()
	if _cooldown > 0.0:
		return

	if not _has_enemy_in_range:
		return

	_projectile_bank += weapon.projectile_count
	var shots: int = int(floor(_projectile_bank))
	if shots < 1:
		_cooldown = weapon.get_attack_interval()
		return

	_projectile_bank -= float(shots)
	_fire_chaotic_volley(shots)
	_cooldown = weapon.get_attack_interval()


func _scan_has_enemy_in_range() -> bool:
	var origin: Vector2 = get_parent().global_position
	var range_sq: float = _get_target_range_sq()
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		if not _is_enemy_alive(enemy_2d):
			continue
		if not _is_valid_target(enemy_2d):
			continue
		if origin.distance_squared_to(enemy_2d.global_position) <= range_sq:
			return true
	return false


func _count_enemies_in_range() -> int:
	var origin: Vector2 = get_parent().global_position
	var range_sq: float = _get_target_range_sq()
	var count := 0
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		if not _is_enemy_alive(enemy_2d):
			continue
		if not _is_valid_target(enemy_2d):
			continue
		if origin.distance_squared_to(enemy_2d.global_position) <= range_sq:
			count += 1
	return count


func _fire_chaotic_volley(shots: int) -> void:
	var origin: Node2D = get_parent()
	var container: Node = get_tree().get_first_node_in_group("projectiles_container")
	if container == null:
		return

	var homing_targets := _find_targets(shots)
	var aim_angle: float = 0.0
	if not homing_targets.is_empty():
		aim_angle = origin.global_position.angle_to_point(homing_targets[0].global_position)

	for i in shots:
		var spread: float = deg_to_rad(randf_range(-CHAOTIC_SPREAD_DEG, CHAOTIC_SPREAD_DEG))
		var direction: Vector2 = Vector2.RIGHT.rotated(aim_angle + spread)
		var target: Node2D = null
		if not homing_targets.is_empty():
			target = homing_targets[i % homing_targets.size()]

		var spawn_pos: Vector2 = origin.global_position + direction * 32.0
		var projectile: Area2D
		if _use_fireballs:
			projectile = _fireball_scene.instantiate() as Area2D
			container.add_child(projectile)
			projectile.global_position = spawn_pos
		else:
			projectile = _spawn_plasma_projectile(container, spawn_pos)
		projectile.setup(origin, direction, weapon, target)

	_notify_visual_shoot(aim_angle, shots)


func _spawn_plasma_projectile(container: Node, world_pos: Vector2) -> Area2D:
	var projectile: Area2D = _acquire_projectile()
	container.add_child(projectile)
	projectile.global_position = world_pos
	if projectile.has_method("activate_for_pool"):
		projectile.activate_for_pool()
	return projectile


func _acquire_projectile() -> Area2D:
	for projectile: Area2D in _projectile_pool:
		if is_instance_valid(projectile) and projectile.get_parent() == null:
			return projectile
	var projectile: Area2D = _projectile_scene.instantiate() as Area2D
	projectile.add_to_group("pooled_projectiles")
	_projectile_pool.append(projectile)
	return projectile


func spawn_ricochet_shot(from_pos: Vector2, exclude_enemy: Node2D = null) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var container: Node = tree.get_first_node_in_group("projectiles_container")
	if container == null:
		return
	var target: Node2D = _find_nearest_living_enemy(from_pos, exclude_enemy)
	if target == null:
		return
	var direction: Vector2 = from_pos.direction_to(target.global_position)
	if direction.length_squared() < 0.0001:
		direction = Vector2.RIGHT.rotated(randf() * TAU)
	var projectile: Area2D = _spawn_plasma_projectile(container, from_pos)
	projectile.setup(get_parent(), direction, weapon, target, true)


func _find_nearest_living_enemy(from_pos: Vector2, exclude: Node2D = null) -> Node2D:
	var nearest: Node2D = null
	var nearest_dist_sq: float = INF
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		if enemy_2d == exclude:
			continue
		if not _is_enemy_alive(enemy_2d):
			continue
		var dist_sq: float = from_pos.distance_squared_to(enemy_2d.global_position)
		if dist_sq < nearest_dist_sq:
			nearest_dist_sq = dist_sq
			nearest = enemy_2d
	return nearest


func _is_enemy_alive(enemy: Node2D) -> bool:
	if not is_instance_valid(enemy):
		return false
	if enemy.has_node("HealthComponent"):
		var health: HealthComponent = enemy.get_node("HealthComponent")
		return health.is_alive()
	return true


func _find_nearest_enemy_at(from_pos: Vector2, use_vision: bool) -> Node2D:
	var nearest: Node2D = null
	var nearest_dist_sq: float = INF
	var range_sq: float = attack_range * attack_range
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		if not _is_enemy_alive(enemy_2d):
			continue
		if use_vision and not _is_valid_target(enemy_2d):
			continue
		var dist_sq: float = from_pos.distance_squared_to(enemy_2d.global_position)
		if dist_sq > range_sq:
			continue
		if dist_sq < nearest_dist_sq:
			nearest_dist_sq = dist_sq
			nearest = enemy_2d
	return nearest


func _find_targets(count: int) -> Array[Node2D]:
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	var sorted: Array[Dictionary] = []
	var origin: Vector2 = get_parent().global_position
	var range_sq: float = _get_target_range_sq()

	for enemy: Node in enemies:
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		if not _is_enemy_alive(enemy_2d):
			continue
		if not _is_valid_target(enemy_2d):
			continue
		var dist_sq: float = origin.distance_squared_to(enemy_2d.global_position)
		if dist_sq <= range_sq:
			sorted.append({"node": enemy_2d, "dist_sq": dist_sq})

	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.dist_sq < b.dist_sq
	)

	var result: Array[Node2D] = []
	for i in mini(count, sorted.size()):
		result.append(sorted[i]["node"])

	while result.size() < count and not sorted.is_empty():
		result.append(sorted[result.size() % sorted.size()]["node"])

	return result


func _get_player() -> Node2D:
	return get_parent() as Node2D


func _get_target_range() -> float:
	var player := _get_player()
	if player and player.has_method("get_vision_radius"):
		return minf(attack_range, player.get_vision_radius())
	return attack_range


func _get_target_range_sq() -> float:
	var range_val: float = _get_target_range()
	return range_val * range_val


func _is_valid_target(enemy: Node2D) -> bool:
	var player := _get_player()
	if player and player.has_method("is_enemy_in_vision"):
		return player.is_enemy_in_vision(enemy)
	return true


func _notify_visual_shoot(world_angle: float, shots: int) -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var visual: Node = parent_node.get_node_or_null("Visual")
	if visual and visual.has_method("play_shoot"):
		visual.play_shoot(world_angle, shots)


func enable_fireball_shots() -> void:
	_use_fireballs = true
	EventBus.player_stats_changed.emit()


func uses_fireballs() -> bool:
	return _use_fireballs


func _get_projectile_scene() -> PackedScene:
	return _fireball_scene if _use_fireballs else _projectile_scene


func add_attack_speed(amount: float) -> void:
	if weapon:
		weapon.attacks_per_second += amount
		EventBus.player_stats_changed.emit()


func add_projectile_count(amount: float) -> void:
	if weapon:
		weapon.projectile_count += amount
		EventBus.player_stats_changed.emit()


func add_projectile_speed(amount: float) -> void:
	if weapon:
		weapon.projectile_speed += amount
		EventBus.player_stats_changed.emit()


func add_damage(amount: int) -> void:
	if weapon:
		weapon.damage += amount
		EventBus.player_stats_changed.emit()


func export_run_state() -> Dictionary:
	_ensure_weapon()
	if weapon == null:
		return {}
	return {
		"damage": weapon.damage,
		"attacks_per_second": weapon.attacks_per_second,
		"projectile_count": weapon.projectile_count,
		"projectile_speed": weapon.projectile_speed,
		"use_fireballs": _use_fireballs,
	}


func import_run_state(state: Dictionary) -> void:
	_ensure_weapon()
	if weapon == null:
		return
	weapon.damage = int(state.get("damage", weapon.damage))
	weapon.attacks_per_second = float(state.get("attacks_per_second", weapon.attacks_per_second))
	weapon.projectile_count = float(state.get("projectile_count", weapon.projectile_count))
	weapon.projectile_speed = float(state.get("projectile_speed", weapon.projectile_speed))
	if state.get("use_fireballs", false) and not _use_fireballs:
		enable_fireball_shots()
	EventBus.player_stats_changed.emit()


func get_display_stats() -> Dictionary:
	_ensure_weapon()
	if weapon == null:
		return {}
	var stats := {
		"damage": weapon.damage,
		"attack_speed": weapon.attacks_per_second,
		"projectile_count": weapon.projectile_count,
		"uses_fireballs": _use_fireballs,
	}
	if get_parent() and get_parent().has_method("get_mythic_ability"):
		stats["mythic_ability"] = UpgradeSystem.get_mythic_display_name(
			get_parent().get_mythic_ability()
		)
	return stats


func _ensure_weapon() -> void:
	if weapon == null:
		_reset_weapon_stats()
