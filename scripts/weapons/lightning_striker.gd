extends Node2D
## Mythic ability — lightning arcs from the player to random enemies in range.

const STRIKE_INTERVAL := 0.7
const STRIKE_RANGE := 880.0
const STRIKES_PER_TICK := 2
const BOLT_DURATION := 0.14

var _weapon: Node = null
var _cooldown: float = 0.0


func setup(weapon_controller: Node) -> void:
	_weapon = weapon_controller
	_cooldown = 0.25


func _physics_process(delta: float) -> void:
	if GameManager.is_run_paused():
		return
	if _weapon == null or not is_instance_valid(_weapon):
		return

	_cooldown -= delta
	if _cooldown > 0.0:
		return

	var targets := _pick_random_targets(STRIKES_PER_TICK)
	if targets.is_empty():
		return

	var damage: int = _get_damage()
	var source: Node = get_parent()
	for target: Node2D in targets:
		_strike_target(target, damage, source)

	_cooldown = STRIKE_INTERVAL


func _get_damage() -> int:
	if _weapon.has_method("get_display_stats"):
		return int(_weapon.get_display_stats().get("damage", 5))
	if "weapon" in _weapon and _weapon.weapon:
		return _weapon.weapon.damage
	return 5


func _pick_random_targets(count: int) -> Array[Node2D]:
	var origin: Vector2 = global_position
	var player: Node2D = get_parent() as Node2D
	var range_sq: float = STRIKE_RANGE * STRIKE_RANGE
	var candidates: Array[Node2D] = []

	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		if player and player.has_method("is_enemy_in_vision") and not player.is_enemy_in_vision(enemy_2d):
			continue
		if origin.distance_squared_to(enemy_2d.global_position) <= range_sq:
			candidates.append(enemy_2d)

	if candidates.is_empty():
		return []

	candidates.shuffle()
	var result: Array[Node2D] = []
	for i in mini(count, candidates.size()):
		result.append(candidates[i])
	return result


func _strike_target(target: Node2D, damage: int, source: Node) -> void:
	if not is_instance_valid(target):
		return
	if target.has_node("HealthComponent"):
		target.get_node("HealthComponent").take_damage(damage, source)
	_spawn_bolt_vfx(target.global_position)


func _spawn_bolt_vfx(target_pos: Vector2) -> void:
	var vfx: Node = get_tree().get_first_node_in_group("vfx_container")
	if vfx == null:
		return

	var bolt := Line2D.new()
	bolt.width = 5.0
	bolt.default_color = Color(0.85, 0.95, 1.0, 1.0)
	bolt.joint_mode = Line2D.LINE_JOINT_ROUND
	bolt.begin_cap_mode = Line2D.LINE_CAP_ROUND
	bolt.end_cap_mode = Line2D.LINE_CAP_ROUND
	bolt.z_index = 54

	var start := global_position
	var end := target_pos
	var mid := (start + end) * 0.5 + Vector2(randf_range(-28.0, 28.0), randf_range(-36.0, 36.0))
	bolt.points = PackedVector2Array([start, mid, end])
	vfx.add_child(bolt)

	var flash := Sprite2D.new()
	flash.texture = preload("res://assets/sprites/lightning_flash.png")
	flash.global_position = target_pos
	flash.scale = Vector2(2.4, 2.4)
	flash.modulate = Color(0.7, 0.9, 1.0, 0.95)
	flash.z_index = 55
	vfx.add_child(flash)

	var tween := create_tween()
	tween.tween_property(bolt, "modulate:a", 0.0, BOLT_DURATION)
	tween.parallel().tween_property(flash, "modulate:a", 0.0, BOLT_DURATION)
	tween.parallel().tween_property(flash, "scale", Vector2(3.6, 3.6), BOLT_DURATION)
	tween.finished.connect(bolt.queue_free)
	tween.finished.connect(flash.queue_free)
