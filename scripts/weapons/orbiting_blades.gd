extends Node2D
## Mythic ability — spinning blades around the player, damage = current shot damage.

const BLADE_COUNT := 4
const ORBIT_RADIUS := 102.0
const ROTATION_SPEED := 2.4
const HIT_RADIUS := 30.0
const HIT_COOLDOWN := 0.38

const BLADE_TEXTURE := preload("res://assets/sprites/orb_blade.png")

var _weapon: Node = null
var _angle: float = 0.0
var _blades: Array[Sprite2D] = []
var _hit_cooldowns: Dictionary = {}


func setup(weapon_controller: Node) -> void:
	_weapon = weapon_controller
	_build_blades()


func _build_blades() -> void:
	for i in BLADE_COUNT:
		var blade := Sprite2D.new()
		blade.texture = BLADE_TEXTURE
		blade.scale = Vector2(2.2, 2.2)
		blade.z_index = 8
		add_child(blade)
		_blades.append(blade)


func _physics_process(delta: float) -> void:
	if GameManager.is_run_paused():
		return
	if _weapon == null or not is_instance_valid(_weapon):
		return

	_angle += ROTATION_SPEED * delta
	var damage: int = _get_damage()
	var source: Node = get_parent()

	for i in BLADE_COUNT:
		var blade_angle: float = _angle + (TAU / float(BLADE_COUNT)) * i
		var offset := Vector2.RIGHT.rotated(blade_angle) * ORBIT_RADIUS
		_blades[i].position = offset
		_blades[i].rotation = blade_angle + PI * 0.5
		_check_blade_hits(global_position + offset, damage, source)

	_decay_cooldowns(delta)


func _get_damage() -> int:
	if _weapon.has_method("get_display_stats"):
		return int(_weapon.get_display_stats().get("damage", 5))
	if "weapon" in _weapon and _weapon.weapon:
		return _weapon.weapon.damage
	return 5


func _check_blade_hits(world_pos: Vector2, damage: int, source: Node) -> void:
	var hit_radius_sq: float = HIT_RADIUS * HIT_RADIUS
	var player: Node2D = get_parent() as Node2D
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		if enemy.is_in_group("bosses"):
			continue
		var enemy_2d := enemy as Node2D
		if player and player.has_method("is_enemy_in_vision") and not player.is_enemy_in_vision(enemy_2d):
			continue
		if world_pos.distance_squared_to(enemy_2d.global_position) > hit_radius_sq:
			continue
		var enemy_id: int = enemy.get_instance_id()
		if _hit_cooldowns.get(enemy_id, 0.0) > 0.0:
			continue
		if enemy.has_node("HealthComponent"):
			enemy.get_node("HealthComponent").take_damage(damage, source)
			_hit_cooldowns[enemy_id] = HIT_COOLDOWN


func _decay_cooldowns(delta: float) -> void:
	var expired: Array = []
	for enemy_id: int in _hit_cooldowns:
		_hit_cooldowns[enemy_id] -= delta
		if _hit_cooldowns[enemy_id] <= 0.0:
			expired.append(enemy_id)
	for enemy_id: int in expired:
		_hit_cooldowns.erase(enemy_id)
