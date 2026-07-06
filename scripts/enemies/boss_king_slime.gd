extends CharacterBody2D
## King Slime boss — spawns at 2000 kills. HP = player_level * 250 + 5000.

const MOVE_SPEED := 75.0
const CONTACT_DAMAGE := 18
const CONTACT_RANGE := 300.0
const CRYSTAL_SCENE: PackedScene = preload("res://scenes/pickups/boss_xp_crystal.tscn")
const CHEST_SCENE: PackedScene = preload("res://scenes/pickups/boss_loot_chest.tscn")

var _target: Node2D = null
var _health: HealthComponent
var _hp_bar: Node2D
var _damage_cooldown: float = 0.0


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	_health = $HealthComponent
	_hp_bar = $HpBar
	_health.died.connect(_on_died)
	_health.health_changed.connect(_on_health_changed)
	_find_target()


func setup(max_hp: int) -> void:
	if _health == null:
		_health = get_node_or_null("HealthComponent") as HealthComponent
	if _health:
		_health.max_hp = maxi(1, max_hp)
		_health.current_hp = _health.max_hp
	_update_hp_bar()


func _physics_process(delta: float) -> void:
	if GameManager.is_run_paused():
		velocity = Vector2.ZERO
		return
	if _target == null:
		_find_target()
		return

	var direction := global_position.direction_to(_target.global_position)
	velocity = direction * MOVE_SPEED
	move_and_slide()

	_damage_cooldown = maxf(0.0, _damage_cooldown - delta)
	if _damage_cooldown <= 0.0 and global_position.distance_to(_target.global_position) < CONTACT_RANGE:
		_deal_contact_damage()


func _deal_contact_damage() -> void:
	if not _target.has_node("HealthComponent"):
		return
	_target.get_node("HealthComponent").take_damage(CONTACT_DAMAGE, self)
	_damage_cooldown = 1.2


func _find_target() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_target = players[0]


func _on_health_changed(current: int, maximum: int) -> void:
	_update_hp_bar(current, maximum)


func _update_hp_bar(current: int = -1, maximum: int = -1) -> void:
	if _hp_bar == null or not _hp_bar.has_method("update_hp"):
		return
	if current < 0 and _health:
		current = _health.current_hp
		maximum = _health.max_hp
	_hp_bar.update_hp(current, maximum)


func _on_died() -> void:
	var death_pos := global_position
	if has_node("Visual"):
		$Visual.visible = false
	EnemyPixelBurst.spawn_from_enemy(self, true)
	BloodSplatter.spawn_boss_pools_at(death_pos, self)
	_spawn_loot(death_pos)
	EventBus.boss_defeated.emit(self)
	EventBus.enemy_killed.emit(self, 0)
	queue_free()


func _spawn_loot(world_pos: Vector2) -> void:
	var container: Node = get_tree().get_first_node_in_group("pickups_container")
	if container == null:
		return

	var crystal: Area2D = CRYSTAL_SCENE.instantiate()
	container.add_child(crystal)
	crystal.global_position = world_pos + Vector2(48.0, -12.0)

	var chest: Node2D = CHEST_SCENE.instantiate()
	container.add_child(chest)
	chest.global_position = world_pos + Vector2(-8.0, 8.0)
