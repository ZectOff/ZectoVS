extends CharacterBody2D
## Basic enemy that chases the player. Supports rarity tiers.

@export var data: EnemyData

var _target: Node2D = null
var _health: HealthComponent
var _damage_cooldown: float = 0.0
var _rarity: EnemyRarity.Tier = EnemyRarity.Tier.COMMON
var _contact_damage: int = 5
var _xp_reward: int = 1

const CONTACT_RANGE_BASE := 52.0
const LOD_DISTANCE_SQ := 1100.0 * 1100.0
const LOD_STEP := 0.14
const ORB_SCENE: PackedScene = preload("res://scenes/pickups/xp_orb.tscn")

var _lod_accum: float = 0.0


func _ready() -> void:
	add_to_group("enemies")
	_health = $HealthComponent
	_health.died.connect(_on_died)
	_find_target()


func setup(enemy_data: EnemyData, rarity: EnemyRarity.Tier = EnemyRarity.Tier.COMMON) -> void:
	data = enemy_data
	_rarity = rarity
	if _health == null:
		_health = get_node_or_null("HealthComponent") as HealthComponent

	var stats: Dictionary = EnemyRarity.build_stats(enemy_data, rarity)
	_contact_damage = stats.get("damage", enemy_data.damage)
	_xp_reward = stats.get("xp_reward", 1)

	if _health:
		_health.max_hp = stats.get("max_hp", enemy_data.max_hp)
		_health.current_hp = _health.max_hp

	if has_node("Visual") and $Visual.has_method("apply_rarity"):
		$Visual.apply_rarity(rarity)

	_apply_collision_scale(EnemyRarity.get_visual_scale(rarity))


func get_rarity() -> EnemyRarity.Tier:
	return _rarity


func _apply_collision_scale(rarity_scale: float) -> void:
	var shape_node: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null or shape_node.shape == null:
		return
	if shape_node.shape is RectangleShape2D:
		var base_size := Vector2(46.0, 40.0)
		shape_node.shape.size = base_size * rarity_scale
		shape_node.position = Vector2(0.0, 8.0 * rarity_scale)


func _physics_process(delta: float) -> void:
	if GameManager.is_run_paused():
		velocity = Vector2.ZERO
		return
	if _target == null:
		_find_target()
		return
	if data == null:
		return

	var dist_sq: float = global_position.distance_squared_to(_target.global_position)
	_update_visual_lod(dist_sq)

	if dist_sq > LOD_DISTANCE_SQ:
		_lod_accum += delta
		if _lod_accum < LOD_STEP:
			return
		delta = _lod_accum
		_lod_accum = 0.0

	var move_speed: float = data.speed
	if _rarity != EnemyRarity.Tier.COMMON:
		move_speed = EnemyRarity.build_stats(data, _rarity).get("speed", data.speed)

	var direction := global_position.direction_to(_target.global_position)
	velocity = direction * move_speed
	move_and_slide()

	_damage_cooldown = maxf(0.0, _damage_cooldown - delta)
	if _damage_cooldown <= 0.0 and dist_sq <= _get_contact_range_sq():
		_deal_contact_damage()


func _get_contact_range() -> float:
	var rarity_scale: float = EnemyRarity.get_visual_scale(_rarity)
	var player_radius: float = 30.0
	var enemy_radius: float = 26.0 * rarity_scale
	return player_radius + enemy_radius + CONTACT_RANGE_BASE * 0.35


func _get_contact_range_sq() -> float:
	var contact_range: float = _get_contact_range()
	return contact_range * contact_range


func _update_visual_lod(dist_sq: float) -> void:
	if not has_node("Visual"):
		return
	var visual: Node = $Visual
	var heavy_lod: bool = dist_sq > LOD_DISTANCE_SQ
	if visual.has_method("set_lod_light"):
		visual.set_lod_light(heavy_lod)


func _deal_contact_damage() -> void:
	if not _target.has_node("HealthComponent"):
		return
	_target.get_node("HealthComponent").take_damage(_contact_damage, self)
	_damage_cooldown = 1.0


func _find_target() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_target = players[0]


func _on_died() -> void:
	_hide_visual()
	EnemyPixelBurst.spawn_from_enemy(self)
	_spawn_blood()
	_spawn_xp_orb()
	EventBus.enemy_killed.emit(self, _xp_reward)
	queue_free()


func _hide_visual() -> void:
	if has_node("Visual"):
		$Visual.visible = false
	collision_layer = 0
	collision_mask = 0


func _spawn_blood() -> void:
	BloodSplatter.spawn_at(global_position, self)


func _spawn_xp_orb() -> void:
	var container: Node = get_tree().get_first_node_in_group("pickups_container")
	if container == null:
		return
	var orb: Area2D = ORB_SCENE.instantiate()
	container.add_child(orb)
	orb.global_position = global_position
	if orb.has_method("setup_from_enemy"):
		orb.setup_from_enemy(_rarity, _xp_reward)
	elif orb.has_method("set_xp_value"):
		orb.set_xp_value(_xp_reward)
	elif "xp_value" in orb:
		orb.xp_value = _xp_reward
