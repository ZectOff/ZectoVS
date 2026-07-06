class_name XpSystem
extends Node
## In-run XP and leveling. Orbs grant XP; multiple level-ups queue upgrade picks.

signal xp_changed(current_xp: int, xp_needed: int, level: int)
signal level_up_pending(new_level: int)

const BASE_XP_PER_LEVEL := 5
const EARLY_LEVEL_CAP := 12
const MID_LEVEL_CAP := 25
const HIGH_LEVEL_CAP := 50
const EARLY_XP_MULT := 0.55
const MID_XP_MULT := 0.78
const HIGH_XP_MULT := 0.58
const HIGH_LEVEL_SOFTNESS := 7.0
const MILESTONE_INTERVAL := 10
const FIRST_MILESTONE_BONUS := 0.10
const MILESTONE_BONUS_STEP := 0.05
const MAX_MILESTONE_LEVEL := 50
const MAX_XP_MULTIPLIER := 1.65
const POST_BOSS_REQUIRED_XP_MULT := 3.5
const POST_BOSS_GAINED_XP_MULT := 0.32

var current_xp: int = 0
var current_level: int = 1
var _pending_levels: Array[int] = []
var _post_boss_phase: bool = false


func _ready() -> void:
	EventBus.xp_orb_collected.connect(_on_orb_collected)
	EventBus.boss_defeated.connect(_on_boss_defeated)


func reset() -> void:
	current_xp = 0
	current_level = 1
	_pending_levels.clear()
	_post_boss_phase = false
	_emit_xp_state()


func _on_boss_defeated(_boss: Node) -> void:
	_post_boss_phase = true
	_emit_xp_state()


func get_xp_multiplier() -> float:
	var bonus := 0.0
	var milestone := MILESTONE_INTERVAL
	var increment := FIRST_MILESTONE_BONUS
	var level_for_milestones := mini(current_level, MAX_MILESTONE_LEVEL)
	while milestone <= level_for_milestones:
		if milestone > EARLY_LEVEL_CAP:
			bonus += increment
		milestone += MILESTONE_INTERVAL
		increment += MILESTONE_BONUS_STEP
	return minf(1.0 + bonus, MAX_XP_MULTIPLIER)


func _get_level_factor() -> float:
	if current_level <= HIGH_LEVEL_CAP:
		return float(current_level)
	var excess := float(current_level - HIGH_LEVEL_CAP)
	return float(HIGH_LEVEL_CAP) + sqrt(excess) * HIGH_LEVEL_SOFTNESS


func _get_level_scale() -> float:
	if current_level < EARLY_LEVEL_CAP:
		return EARLY_XP_MULT
	if current_level < MID_LEVEL_CAP:
		return MID_XP_MULT
	if current_level <= HIGH_LEVEL_CAP:
		return MID_XP_MULT
	return HIGH_XP_MULT


func get_xp_for_next_level() -> int:
	var level_factor := _get_level_factor()
	var level_scale := _get_level_scale()
	var base_xp: int = maxi(3, int(round(level_factor * float(BASE_XP_PER_LEVEL) * level_scale)))
	var required: float = float(base_xp) * get_xp_multiplier()
	if _post_boss_phase:
		required *= POST_BOSS_REQUIRED_XP_MULT
	return int(ceil(required))


func add_xp(amount: int = 1) -> void:
	var gained: float = float(amount)
	if _post_boss_phase:
		gained *= POST_BOSS_GAINED_XP_MULT
	var bonus_mult: float = _get_player_xp_gain_bonus()
	if bonus_mult > 0.0:
		gained *= 1.0 + bonus_mult
	current_xp += maxi(1, int(floor(gained)))
	_emit_xp_state()
	_try_level_up()


func _get_player_xp_gain_bonus() -> float:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and player.has_method("get_xp_gain_bonus_multiplier"):
		return player.get_xp_gain_bonus_multiplier()
	return 0.0


func _emit_xp_state() -> void:
	var needed := get_xp_for_next_level()
	xp_changed.emit(current_xp, needed, current_level)
	EventBus.xp_changed.emit(current_xp, needed, current_level)


func _try_level_up() -> void:
	var needed := get_xp_for_next_level()
	var gained_levels := false
	while current_xp >= needed:
		current_xp -= needed
		current_level += 1
		_pending_levels.append(current_level)
		EventBus.player_leveled_up.emit(current_level)
		needed = get_xp_for_next_level()
		gained_levels = true

	_emit_xp_state()
	if gained_levels and not _pending_levels.is_empty():
		level_up_pending.emit(_pending_levels[0])


func consume_level_up_popup() -> void:
	if _pending_levels.is_empty():
		return
	_pending_levels.pop_front()


func peek_pending_level() -> int:
	if _pending_levels.is_empty():
		return current_level
	return _pending_levels[0]


func has_pending_level_up() -> bool:
	return not _pending_levels.is_empty()


func get_pending_level_count() -> int:
	return _pending_levels.size()


func _on_orb_collected(_orb: Node, amount: int) -> void:
	add_xp(amount)
