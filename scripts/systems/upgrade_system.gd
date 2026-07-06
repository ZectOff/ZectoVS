class_name UpgradeSystem
extends Node
## Runtime stat upgrades applied during a run.

const ORBITING_BLADES := preload("res://scripts/weapons/orbiting_blades.gd")
const LIGHTNING_STRIKER := preload("res://scripts/weapons/lightning_striker.gd")

const DAMAGE_AMOUNTS: Array[int] = [5, 10, 25]
const HP_ROLLS: Array[int] = [10, 20, 30]
const PICKUP_PERCENT_ROLLS: Array[int] = [5, 10, 15]
const VISION_PERCENT_ROLLS: Array[int] = [8, 12, 18]
const RICOCHET_ROLLS: Array[int] = [15, 20, 25]
const SPEED_ROLLS: Array[float] = [0.25, 0.5, 0.75]
const ATTACK_SPEED_ROLLS: Array[float] = [0.25, 0.5, 0.75]
const PROJECTILE_COUNT_ROLLS: Array[float] = [0.4, 0.6, 0.8]
const PROJECTILE_SPEED_ROLLS: Array[float] = [0.4, 0.6, 0.8]
const XP_GAIN_ROLLS: Array[float] = [5.0, 7.5, 10.0]
const XP_BOOST_OFFER_CHANCE := 0.38
const XP_GAIN_UPGRADE: Dictionary = {
	"id": "xp_gain",
	"title": "Бонус опыта",
	"detail": "+7.5% опыта",
	"icon": "res://assets/sprites/ui_star.png",
	"roll_xp_gain": true,
}

const UPGRADE_POOL: Array[Dictionary] = [
	{
		"id": "attack_speed",
		"title": "Скорость атаки",
		"detail": "+0.5 выстр/с",
		"icon": "res://assets/sprites/upgrades/upgrade_attack_speed.png",
		"roll_attack_speed": true,
	},
	{
		"id": "hp",
		"title": "Здоровье",
		"detail": "+10 HP",
		"icon": "res://assets/sprites/upgrades/upgrade_hp.png",
		"roll_hp": true,
	},
	{
		"id": "projectiles",
		"title": "Снаряды",
		"detail": "+0.6 снаряда",
		"icon": "res://assets/sprites/upgrades/upgrade_projectiles.png",
		"roll_projectiles": true,
	},
	{
		"id": "speed",
		"title": "Скорость бега",
		"detail": "+0.5",
		"icon": "res://assets/sprites/upgrades/upgrade_speed.png",
		"roll_speed": true,
	},
	{
		"id": "pickup_range",
		"title": "Сбор сфер",
		"detail": "+10% радиус",
		"icon": "res://assets/sprites/upgrades/upgrade_pickup.png",
		"roll_pickup": true,
	},
	{
		"id": "vision_radius",
		"title": "Радиус обзора",
		"detail": "+12% обзор",
		"icon": "res://assets/sprites/upgrades/upgrade_vision.png",
		"roll_vision": true,
	},
	{
		"id": "projectile_speed",
		"title": "Скорость снаряда",
		"detail": "+60 скорости",
		"icon": "res://assets/sprites/upgrades/upgrade_projectile_speed.png",
		"roll_projectile_speed": true,
	},
	{
		"id": "damage",
		"title": "Усиление урона",
		"detail": "+5 урона",
		"icon": "res://assets/sprites/upgrades/upgrade_damage.png",
		"roll_damage": true,
	},
	{
		"id": "ricochet",
		"title": "Рикошет",
		"detail": "+15% шанс",
		"icon": "res://assets/sprites/upgrades/upgrade_ricochet.png",
		"roll_ricochet": true,
	},
]

const MYTHIC_UPGRADE_POOL: Array[Dictionary] = [
	{
		"id": "mythic_blades",
		"title": "Клинки вихря",
		"detail": "Вращаются вокруг вас. Урон = выстрелу",
		"icon": "res://assets/sprites/upgrades/upgrade_mythic_blades.png",
		"style": "mythic",
	},
	{
		"id": "mythic_fireballs",
		"title": "Огненные шары",
		"detail": "Заменяют пули. Взрыв по области",
		"icon": "res://assets/sprites/upgrades/upgrade_mythic_fireballs.png",
		"style": "mythic",
	},
	{
		"id": "mythic_lightning",
		"title": "Грозовой кара",
		"detail": "Молнии бьют по случайным врагам",
		"icon": "res://assets/sprites/upgrades/upgrade_mythic_lightning.png",
		"style": "mythic",
	},
]


static func roll_choices(count: int = 3, player: CharacterBody2D = null, level: int = 1) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for entry in UPGRADE_POOL:
		if entry.get("id") == "ricochet":
			if player != null and player.has_method("is_ricochet_maxed") and player.is_ricochet_maxed():
				continue
		pool.append(_roll_choice_values(entry.duplicate()))

	if player != null and player.has_method("can_offer_xp_boost") and player.can_offer_xp_boost(level):
		if randf() < XP_BOOST_OFFER_CHANCE:
			pool.append(_roll_choice_values(XP_GAIN_UPGRADE.duplicate()))
			player.mark_xp_boost_offered(level)

	pool.shuffle()
	return pool.slice(0, mini(count, pool.size()))


static func _roll_choice_values(choice: Dictionary) -> Dictionary:
	if choice.get("roll_damage", false):
		var amount: int = DAMAGE_AMOUNTS.pick_random()
		choice["value"] = amount
		choice["id"] = "damage_%d" % amount
		choice["detail"] = "+%d урона" % amount
	elif choice.get("roll_pickup", false):
		var pct: int = PICKUP_PERCENT_ROLLS.pick_random()
		choice["value"] = pct
		choice["id"] = "pickup_range_%d" % pct
		choice["detail"] = "+%d%% радиус" % pct
	elif choice.get("roll_vision", false):
		var pct: int = VISION_PERCENT_ROLLS.pick_random()
		choice["value"] = pct
		choice["id"] = "vision_radius_%d" % pct
		choice["detail"] = "+%d%% обзор" % pct
	elif choice.get("roll_speed", false):
		var roll: float = SPEED_ROLLS.pick_random()
		choice["value"] = roll
		choice["id"] = "speed_%.2f" % roll
		choice["detail"] = "+%.2f скорости" % roll
	elif choice.get("roll_attack_speed", false):
		var roll: float = ATTACK_SPEED_ROLLS.pick_random()
		choice["value"] = roll
		choice["id"] = "attack_speed_%.2f" % roll
		choice["detail"] = "+%.2f выстр/с" % roll
	elif choice.get("roll_projectiles", false):
		var roll: float = PROJECTILE_COUNT_ROLLS.pick_random()
		choice["value"] = roll
		choice["id"] = "projectiles_%.1f" % roll
		choice["detail"] = "+%.1f снаряда" % roll
	elif choice.get("roll_projectile_speed", false):
		var roll: float = PROJECTILE_SPEED_ROLLS.pick_random()
		choice["value"] = roll
		choice["id"] = "projectile_speed_%.1f" % roll
		choice["detail"] = "+%.1f скорости" % roll
	elif choice.get("roll_xp_gain", false):
		var roll: float = XP_GAIN_ROLLS.pick_random()
		choice["value"] = roll
		choice["id"] = "xp_gain_%.1f" % roll
		choice["detail"] = "+%.1f%% опыта" % roll
	elif choice.get("roll_hp", false):
		var amount: int = HP_ROLLS.pick_random()
		choice["value"] = amount
		choice["id"] = "hp_%d" % amount
		choice["detail"] = "+%d HP" % amount
	elif choice.get("roll_ricochet", false):
		var pct: int = RICOCHET_ROLLS.pick_random()
		choice["value"] = pct
		choice["id"] = "ricochet_%d" % pct
		choice["detail"] = "+%d%% рикошет" % pct
	return _assign_rarity_tier(choice)


const RARITY_NAMES: Array[String] = ["Редкий", "Эпический", "Легендарный"]


static func _assign_rarity_tier(choice: Dictionary) -> Dictionary:
	if choice.get("style", "") == "mythic":
		choice["rarity_tier"] = 3
		choice["rarity_name"] = "Мифический"
		return choice
	var tier: int = 0
	if choice.has("value"):
		tier = _tier_index_for_value(choice, choice["value"])
	choice["rarity_tier"] = tier
	choice["rarity_name"] = RARITY_NAMES[clampi(tier, 0, RARITY_NAMES.size() - 1)]
	return choice


static func _tier_index_for_value(choice: Dictionary, value: Variant) -> int:
	if choice.get("roll_damage", false) or str(choice.get("id", "")).begins_with("damage_"):
		return clampi(DAMAGE_AMOUNTS.find(int(value)), 0, 2)
	if choice.get("roll_hp", false) or str(choice.get("id", "")).begins_with("hp_"):
		return clampi(HP_ROLLS.find(int(value)), 0, 2)
	if choice.get("roll_pickup", false) or str(choice.get("id", "")).begins_with("pickup_range_"):
		return clampi(PICKUP_PERCENT_ROLLS.find(int(value)), 0, 2)
	if choice.get("roll_vision", false) or str(choice.get("id", "")).begins_with("vision_radius_"):
		return clampi(VISION_PERCENT_ROLLS.find(int(value)), 0, 2)
	if choice.get("roll_ricochet", false) or str(choice.get("id", "")).begins_with("ricochet_"):
		return clampi(RICOCHET_ROLLS.find(int(value)), 0, 2)
	if choice.get("roll_xp_gain", false) or str(choice.get("id", "")).begins_with("xp_gain_"):
		return clampi(XP_GAIN_ROLLS.find(float(value)), 0, 2)

	var float_val: float = float(value)
	var low_mid_high: Array[float] = [0.25, 0.5, 0.75]
	if choice.get("roll_speed", false) or choice.get("roll_attack_speed", false):
		return _nearest_tier_index(float_val, low_mid_high)
	if choice.get("roll_projectiles", false) or choice.get("roll_projectile_speed", false):
		return _nearest_tier_index(float_val, [0.4, 0.6, 0.8])
	return 0


static func _nearest_tier_index(value: float, steps: Array[float]) -> int:
	var best_idx := 0
	var best_diff := INF
	for i in steps.size():
		var diff: float = absf(value - float(steps[i]))
		if diff < best_diff:
			best_diff = diff
			best_idx = i
	return best_idx


static func roll_mythic_choices(count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for entry in MYTHIC_UPGRADE_POOL:
		var choice: Dictionary = entry.duplicate()
		choice["rarity_tier"] = 3
		choice["rarity_name"] = "Мифический"
		pool.append(choice)
	pool.shuffle()
	return pool.slice(0, mini(count, pool.size()))


static func apply_from_choice(player: CharacterBody2D, choice: Dictionary, level: int = 1) -> void:
	var upgrade_id: String = choice.get("id", "")
	if choice.has("value"):
		apply_value(player, upgrade_id, choice["value"], level)
	else:
		apply(player, upgrade_id)


static func apply_value(
	player: CharacterBody2D,
	upgrade_id: String,
	value: Variant,
	level: int = 1
) -> void:
	if upgrade_id.begins_with("damage_"):
		if player.has_node("WeaponController"):
			var weapon: Node = player.get_node("WeaponController")
			if weapon.has_method("add_damage"):
				weapon.add_damage(int(value))
		return

	if upgrade_id.begins_with("pickup_range_"):
		if player.has_method("multiply_pickup_range"):
			player.multiply_pickup_range(1.0 + float(value) / 100.0)
			EventBus.player_stats_changed.emit()
		return

	if upgrade_id.begins_with("vision_radius_"):
		if player.has_method("multiply_vision_radius"):
			player.multiply_vision_radius(1.0 + float(value) / 100.0)
			EventBus.player_stats_changed.emit()
		return

	if upgrade_id.begins_with("speed_"):
		if player.has_method("add_move_speed_bonus"):
			player.add_move_speed_bonus(float(value) * 25.0)
		return

	if upgrade_id.begins_with("attack_speed_"):
		if player.has_node("WeaponController"):
			var weapon: Node = player.get_node("WeaponController")
			if weapon.has_method("add_attack_speed"):
				weapon.add_attack_speed(float(value))
		return

	if upgrade_id.begins_with("projectiles_"):
		if player.has_node("WeaponController"):
			var weapon: Node = player.get_node("WeaponController")
			if weapon.has_method("add_projectile_count"):
				weapon.add_projectile_count(float(value))
		return

	if upgrade_id.begins_with("projectile_speed_"):
		if player.has_node("WeaponController"):
			var weapon: Node = player.get_node("WeaponController")
			if weapon.has_method("add_projectile_speed"):
				weapon.add_projectile_speed(float(value) * 100.0)
		return

	if upgrade_id.begins_with("xp_gain_"):
		if player.has_method("add_xp_gain_bonus"):
			player.add_xp_gain_bonus(float(value) / 100.0, level)
			EventBus.player_stats_changed.emit()
		return

	if upgrade_id.begins_with("hp_"):
		if player.has_node("HealthComponent"):
			var health: HealthComponent = player.get_node("HealthComponent")
			var amount: int = int(value)
			health.max_hp += amount
			health.heal(amount)
			EventBus.player_stats_changed.emit()
		return

	if upgrade_id.begins_with("ricochet_"):
		if player.has_method("add_ricochet_chance"):
			player.add_ricochet_chance(float(value))
		return

	apply(player, upgrade_id)


static func apply_mythic(player: CharacterBody2D, upgrade_id: String) -> bool:
	if player.has_method("has_mythic_ability") and player.has_mythic_ability():
		return false

	match upgrade_id:
		"mythic_blades":
			if not player.has_node("WeaponController"):
				return false
			var weapon: Node = player.get_node("WeaponController")
			var blades: Node2D = ORBITING_BLADES.new()
			player.add_child(blades)
			if blades.has_method("setup"):
				blades.setup(weapon)
		"mythic_fireballs":
			if player.has_node("WeaponController"):
				var weapon: Node = player.get_node("WeaponController")
				if weapon.has_method("enable_fireball_shots"):
					weapon.enable_fireball_shots()
		"mythic_lightning":
			if not player.has_node("WeaponController"):
				return false
			var weapon: Node = player.get_node("WeaponController")
			var striker: Node2D = LIGHTNING_STRIKER.new()
			player.add_child(striker)
			if striker.has_method("setup"):
				striker.setup(weapon)
		_:
			return false

	if player.has_method("set_mythic_ability"):
		player.set_mythic_ability(upgrade_id)
	EventBus.player_stats_changed.emit()
	return true


static func get_mythic_display_name(upgrade_id: String) -> String:
	for entry in MYTHIC_UPGRADE_POOL:
		if entry.get("id", "") == upgrade_id:
			return entry.get("title", "")
	return ""


static func apply(player: CharacterBody2D, upgrade_id: String) -> void:
	if upgrade_id.begins_with("damage_"):
		var amount: int = int(upgrade_id.trim_prefix("damage_"))
		if player.has_node("WeaponController"):
			var weapon: Node = player.get_node("WeaponController")
			if weapon.has_method("add_damage"):
				weapon.add_damage(amount)
		return

	if upgrade_id.begins_with("hp_"):
		var amount: int = int(upgrade_id.trim_prefix("hp_"))
		if player.has_node("HealthComponent"):
			var health: HealthComponent = player.get_node("HealthComponent")
			health.max_hp += amount
			health.heal(amount)
			EventBus.player_stats_changed.emit()
		return

	match upgrade_id:
		"hp":
			if player.has_node("HealthComponent"):
				var health: HealthComponent = player.get_node("HealthComponent")
				health.max_hp += 10
				health.heal(10)
				EventBus.player_stats_changed.emit()
