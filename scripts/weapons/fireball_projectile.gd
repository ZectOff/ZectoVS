extends Area2D
## Mythic fireball — homing shot that explodes on hit, damaging nearby enemies.

@export var speed: float = 400.0
@export var damage: int = 10
@export var lifetime: float = 2.4

const HIT_DISTANCE := 20.0
const HOMING_SMOOTH := 14.0
const EXPLOSION_RADIUS := 128.0
const NO_TARGET_TIMEOUT := 0.4

var direction: Vector2 = Vector2.RIGHT
var _source: Node = null
var _target: Node2D = null
var _life_timer: float = 0.0
var _no_target_timer: float = 0.0


func setup(source: Node, dir: Vector2, weapon: WeaponData, target: Node2D = null) -> void:
	_source = source
	_target = target
	direction = dir.normalized()
	if weapon:
		speed = weapon.projectile_speed * 0.85
		damage = weapon.damage
	rotation = direction.angle()
	_life_timer = lifetime
	_no_target_timer = 0.0


func _physics_process(delta: float) -> void:
	if GameManager.is_run_paused():
		return
	_life_timer -= delta
	if _life_timer <= 0.0:
		queue_free()
		return

	if _target == null or not is_instance_valid(_target):
		_target = _find_nearest_enemy()

	if _target and is_instance_valid(_target):
		_no_target_timer = 0.0
		var to_target: Vector2 = _target.global_position - global_position
		if to_target.length() <= HIT_DISTANCE:
			_explode()
			return
		var desired_angle: float = to_target.angle()
		var current_angle: float = direction.angle()
		var turn_step: float = clampf(HOMING_SMOOTH * delta, 0.0, 1.0)
		var new_angle: float = lerp_angle(current_angle, desired_angle, turn_step)
		direction = Vector2.RIGHT.rotated(new_angle)
		rotation = new_angle
	else:
		_no_target_timer += delta
		if _no_target_timer >= NO_TARGET_TIMEOUT:
			queue_free()
			return

	global_position += direction * speed * delta

	if not ArenaConfig.is_inside(global_position):
		queue_free()


func _find_nearest_enemy() -> Node2D:
	var nearest: Node2D = null
	var nearest_dist_sq: float = INF
	var origin: Vector2 = global_position
	var player: Node2D = _source as Node2D if _source is Node2D else null
	if player:
		origin = player.global_position

	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		if player and player.has_method("is_enemy_in_vision") and not player.is_enemy_in_vision(enemy_2d):
			continue
		var dist_sq: float = origin.distance_squared_to(enemy_2d.global_position)
		if dist_sq < nearest_dist_sq:
			nearest_dist_sq = dist_sq
			nearest = enemy_2d
	return nearest


func _explode() -> void:
	_spawn_explosion_vfx()
	var radius_sq: float = EXPLOSION_RADIUS * EXPLOSION_RADIUS
	var player: Node2D = _source as Node2D if _source is Node2D else null
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		var enemy_2d := enemy as Node2D
		if player and player.has_method("is_enemy_in_vision") and not player.is_enemy_in_vision(enemy_2d):
			continue
		if global_position.distance_squared_to(enemy_2d.global_position) > radius_sq:
			continue
		if enemy.has_node("HealthComponent"):
			enemy.get_node("HealthComponent").take_damage(damage, _source)
	queue_free()


func _spawn_explosion_vfx() -> void:
	var vfx: Node = get_tree().get_first_node_in_group("vfx_container")
	if vfx == null:
		return
	var burst := Sprite2D.new()
	burst.texture = preload("res://assets/sprites/fireball_burst.png")
	burst.global_position = global_position
	burst.scale = Vector2(3.6, 3.6)
	burst.modulate = Color(1.0, 0.7, 0.25, 0.95)
	burst.z_index = 55
	vfx.add_child(burst)
	var tween := burst.create_tween()
	tween.tween_property(burst, "scale", Vector2(5.2, 5.2), 0.18)
	tween.parallel().tween_property(burst, "modulate:a", 0.0, 0.22)
	tween.finished.connect(burst.queue_free)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("enemies"):
		return
	_explode()
