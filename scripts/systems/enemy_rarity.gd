class_name EnemyRarity
## Enemy rarity tiers: color, XP, stats and spawn weights by kill count.

enum Tier {
	COMMON,
	UNCOMMON,
	RARE,
	EPIC,
	LEGENDARY,
}

const XP_REWARD: Dictionary = {
	Tier.COMMON: 1,
	Tier.UNCOMMON: 2,
	Tier.RARE: 5,
	Tier.EPIC: 5,
	Tier.LEGENDARY: 25,
}

const DISPLAY_NAME: Dictionary = {
	Tier.COMMON: "Обычный",
	Tier.UNCOMMON: "Редкий",
	Tier.RARE: "Эпический",
	Tier.EPIC: "Легендарный",
	Tier.LEGENDARY: "Мифический",
}

const BODY_TEXTURES: Dictionary = {
	Tier.COMMON: "res://assets/sprites/enemy_common.png",
	Tier.UNCOMMON: "res://assets/sprites/enemy_uncommon.png",
	Tier.RARE: "res://assets/sprites/enemy_rare.png",
	Tier.EPIC: "res://assets/sprites/enemy_epic.png",
	Tier.LEGENDARY: "res://assets/sprites/enemy_legendary.png",
}

const VISUAL_SCALE: Dictionary = {
	Tier.COMMON: 1.0,
	Tier.UNCOMMON: 1.18,
	Tier.RARE: 1.28,
	Tier.EPIC: 1.38,
	Tier.LEGENDARY: 1.52,
}

const MAX_HP: Dictionary = {
	Tier.COMMON: 10,
	Tier.UNCOMMON: 20,
	Tier.RARE: 100,
	Tier.EPIC: 250,
	Tier.LEGENDARY: 1000,
}

const SPEED_BONUS: Dictionary = {
	Tier.COMMON: 0.0,
	Tier.UNCOMMON: 5.0,
	Tier.RARE: 10.0,
	Tier.EPIC: 15.0,
	Tier.LEGENDARY: 25.0,
}

const DAMAGE_MULT: Dictionary = {
	Tier.COMMON: 1.0,
	Tier.UNCOMMON: 1.4,
	Tier.RARE: 2.0,
	Tier.EPIC: 2.8,
	Tier.LEGENDARY: 4.0,
}


const RARITY_KEYFRAMES: Array[Dictionary] = [
	# Только зелёные
	{"kill": 0, "weights": {Tier.COMMON: 1.0}},
	{"kill": 80, "weights": {Tier.COMMON: 1.0}},
	# Зелёные + появление синих
	{"kill": 120, "weights": {Tier.COMMON: 0.90, Tier.UNCOMMON: 0.10}},
	{"kill": 160, "weights": {Tier.COMMON: 0.72, Tier.UNCOMMON: 0.28}},
	{"kill": 200, "weights": {Tier.COMMON: 0.50, Tier.UNCOMMON: 0.50}},
	{"kill": 240, "weights": {Tier.COMMON: 0.25, Tier.UNCOMMON: 0.75}},
	{"kill": 270, "weights": {Tier.COMMON: 0.06, Tier.UNCOMMON: 0.94}},
	# Только синие
	{"kill": 280, "weights": {Tier.UNCOMMON: 1.0}},
	{"kill": 500, "weights": {Tier.UNCOMMON: 1.0}},
	# Синие + появление фиолетовых
	{"kill": 540, "weights": {Tier.UNCOMMON: 0.88, Tier.RARE: 0.12}},
	{"kill": 580, "weights": {Tier.UNCOMMON: 0.65, Tier.RARE: 0.35}},
	{"kill": 620, "weights": {Tier.UNCOMMON: 0.42, Tier.RARE: 0.58}},
	{"kill": 660, "weights": {Tier.UNCOMMON: 0.20, Tier.RARE: 0.80}},
	{"kill": 700, "weights": {Tier.UNCOMMON: 0.06, Tier.RARE: 0.94}},
	# Только фиолетовые
	{"kill": 720, "weights": {Tier.RARE: 1.0}},
	{"kill": 940, "weights": {Tier.RARE: 1.0}},
	# Фиолетовые + появление жёлтых
	{"kill": 980, "weights": {Tier.RARE: 0.88, Tier.EPIC: 0.12}},
	{"kill": 1020, "weights": {Tier.RARE: 0.62, Tier.EPIC: 0.38}},
	{"kill": 1060, "weights": {Tier.RARE: 0.38, Tier.EPIC: 0.62}},
	{"kill": 1100, "weights": {Tier.RARE: 0.14, Tier.EPIC: 0.86}},
	{"kill": 1140, "weights": {Tier.RARE: 0.04, Tier.EPIC: 0.96}},
	# Только жёлтые
	{"kill": 1160, "weights": {Tier.EPIC: 1.0}},
	{"kill": 1380, "weights": {Tier.EPIC: 1.0}},
	# Жёлтые + появление красных
	{"kill": 1420, "weights": {Tier.EPIC: 0.88, Tier.LEGENDARY: 0.12}},
	{"kill": 1480, "weights": {Tier.EPIC: 0.58, Tier.LEGENDARY: 0.42}},
	{"kill": 1540, "weights": {Tier.EPIC: 0.28, Tier.LEGENDARY: 0.72}},
	{"kill": 1580, "weights": {Tier.EPIC: 0.08, Tier.LEGENDARY: 0.92}},
	# Только красные до босса
	{"kill": 1600, "weights": {Tier.LEGENDARY: 1.0}},
	{"kill": 2000, "weights": {Tier.LEGENDARY: 1.0}},
]


static func roll_for_kills(kill_count: int, max_tier: Tier = Tier.LEGENDARY) -> Tier:
	var weights := _filter_weights_by_max_tier(_weights_at_kills(kill_count), max_tier)
	if weights.is_empty():
		return max_tier
	return _weighted_pick(weights)


static func _filter_weights_by_max_tier(weights: Array[Dictionary], max_tier: Tier) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in weights:
		if entry.get("tier", Tier.COMMON) <= max_tier:
			result.append(entry)
	return result


static func _weights_at_kills(kill_count: int) -> Array[Dictionary]:
	var blended: Dictionary = _interpolate_keyframes(kill_count)
	var result: Array[Dictionary] = []
	for tier: Tier in blended:
		result.append({"tier": tier, "weight": blended[tier]})
	return result


static func _interpolate_keyframes(kill_count: int) -> Dictionary:
	if RARITY_KEYFRAMES.is_empty():
		return {Tier.COMMON: 1.0}

	if kill_count <= int(RARITY_KEYFRAMES[0]["kill"]):
		return (RARITY_KEYFRAMES[0]["weights"] as Dictionary).duplicate()

	var last_idx := RARITY_KEYFRAMES.size() - 1
	if kill_count >= int(RARITY_KEYFRAMES[last_idx]["kill"]):
		return (RARITY_KEYFRAMES[last_idx]["weights"] as Dictionary).duplicate()

	for i in range(1, RARITY_KEYFRAMES.size()):
		var prev: Dictionary = RARITY_KEYFRAMES[i - 1]
		var next: Dictionary = RARITY_KEYFRAMES[i]
		var prev_kill: int = int(prev["kill"])
		var next_kill: int = int(next["kill"])
		if kill_count < next_kill:
			var t := float(kill_count - prev_kill) / float(next_kill - prev_kill)
			return _lerp_weights(prev["weights"] as Dictionary, next["weights"] as Dictionary, t)

	return (RARITY_KEYFRAMES[last_idx]["weights"] as Dictionary).duplicate()


static func _lerp_weights(from: Dictionary, to: Dictionary, t: float) -> Dictionary:
	var result: Dictionary = {}
	for tier: Tier in [Tier.COMMON, Tier.UNCOMMON, Tier.RARE, Tier.EPIC, Tier.LEGENDARY]:
		var weight := lerpf(float(from.get(tier, 0.0)), float(to.get(tier, 0.0)), t)
		if weight > 0.001:
			result[tier] = weight
	return result


static func get_xp(tier: Tier) -> int:
	return XP_REWARD.get(tier, 1)


static func get_visual_scale(tier: Tier) -> float:
	return VISUAL_SCALE.get(tier, 1.0)


static func build_stats(base: EnemyData, tier: Tier) -> Dictionary:
	return {
		"max_hp": MAX_HP.get(tier, 10),
		"speed": base.speed + SPEED_BONUS.get(tier, 0.0),
		"damage": maxi(1, int(base.damage * DAMAGE_MULT.get(tier, 1.0))),
		"xp_reward": get_xp(tier),
	}


static func get_body_texture_path(tier: Tier) -> String:
	return BODY_TEXTURES.get(tier, BODY_TEXTURES[Tier.COMMON])


static func _weighted_pick(weights: Array[Dictionary]) -> Tier:
	var total := 0.0
	for entry: Dictionary in weights:
		total += entry.get("weight", 0.0)
	if total <= 0.0:
		return Tier.COMMON

	var roll := randf() * total
	var cumulative := 0.0
	for entry: Dictionary in weights:
		cumulative += entry.get("weight", 0.0)
		if roll <= cumulative:
			return entry.get("tier", Tier.COMMON)
	return weights.back().get("tier", Tier.COMMON)
