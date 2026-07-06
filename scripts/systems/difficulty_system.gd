extends Node
## Scales enemy pressure and spawns the king slime boss at 2000 kills.

const KILL_THRESHOLDS: Array[int] = [0, 50, 100, 200, 500]
const BOSS_KILL_THRESHOLD := 2000

const BOSS_SCENE: PackedScene = preload("res://scenes/enemies/boss_king_slime.tscn")

const TIER_SETTINGS: Array[Dictionary] = [
	{"spawn_interval": 0.78, "max_alive": 55, "spawn_count": 1, "label": "I"},
	{"spawn_interval": 0.62, "max_alive": 75, "spawn_count": 2, "label": "II"},
	{"spawn_interval": 0.5, "max_alive": 95, "spawn_count": 2, "label": "III"},
	{"spawn_interval": 0.38, "max_alive": 125, "spawn_count": 2, "label": "IV"},
	{"spawn_interval": 0.28, "max_alive": 165, "spawn_count": 3, "label": "V"},
]

const POST_BOSS_SETTINGS: Dictionary = {
	"spawn_interval": 0.22,
	"max_alive": 130,
	"spawn_count": 2,
	"label": "АД",
}

var kill_count: int = 0
var current_tier: int = 0
var post_boss_phase: bool = false
var _boss_spawned: bool = false


func _ready() -> void:
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.boss_defeated.connect(_on_boss_defeated)


func reset() -> void:
	kill_count = 0
	current_tier = 0
	post_boss_phase = false
	_boss_spawned = false
	_apply_tier(0)


func get_kill_count() -> int:
	return kill_count


func try_spawn_boss_if_ready() -> void:
	if kill_count >= BOSS_KILL_THRESHOLD and not _boss_spawned:
		_spawn_boss()


func get_tier_settings() -> Dictionary:
	return TIER_SETTINGS[current_tier]


func _on_enemy_killed(enemy: Node, _xp: int) -> void:
	if not is_instance_valid(enemy):
		return
	if enemy.is_in_group("bosses"):
		return

	kill_count += 1

	if kill_count >= BOSS_KILL_THRESHOLD and not _boss_spawned:
		_spawn_boss()

	var new_tier := _get_tier_for_kills(kill_count)
	if new_tier != current_tier:
		current_tier = new_tier
		_apply_tier(current_tier)
		EventBus.difficulty_tier_changed.emit(current_tier, kill_count)


func _spawn_boss() -> void:
	if _boss_spawned:
		return

	var arena: Node = get_parent()
	if arena == null:
		push_warning("Boss spawn failed: no arena parent")
		return

	var player: Node2D = arena.get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		push_warning("Boss spawn failed: player not found, retrying next kill")
		return

	var xp_system: XpSystem = arena.get_node_or_null("XpSystem") as XpSystem
	var player_level: int = xp_system.current_level if xp_system else 1
	var boss_hp: int = player_level * 250 + 5000

	var boss: CharacterBody2D = BOSS_SCENE.instantiate()
	boss.global_position = ArenaConfig.clamp_position(
		player.global_position + Vector2(0.0, -360.0),
		Vector2(78.0, 78.0)
	)
	arena.add_child(boss)
	if boss.has_method("setup"):
		boss.setup(boss_hp)

	_boss_spawned = true
	EventBus.boss_spawned.emit(boss, boss_hp)


func _on_boss_defeated(_boss: Node) -> void:
	post_boss_phase = true
	_apply_post_boss_phase()
	EventBus.difficulty_tier_changed.emit(-1, kill_count)


func _get_tier_for_kills(kills: int) -> int:
	var tier := 0
	for i in KILL_THRESHOLDS.size():
		if kills >= KILL_THRESHOLDS[i]:
			tier = i
	return tier


func _apply_tier(tier: int) -> void:
	if post_boss_phase:
		_apply_post_boss_phase()
		return
	var settings: Dictionary = TIER_SETTINGS[tier]
	var spawn_system: SpawnSystem = get_parent().get_node("SpawnSystem") as SpawnSystem
	if spawn_system:
		spawn_system.apply_difficulty(settings)


func _apply_post_boss_phase() -> void:
	var spawn_system: SpawnSystem = get_parent().get_node("SpawnSystem") as SpawnSystem
	if spawn_system:
		spawn_system.apply_difficulty(POST_BOSS_SETTINGS)
