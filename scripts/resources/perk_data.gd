class_name PerkData
extends GameResource

enum PerkType { STAT_BOOST, WEAPON_MOD, SPECIAL }

@export var perk_type: PerkType = PerkType.STAT_BOOST
@export var max_rank: int = 5
@export var stat_key: String = ""
@export var value_per_rank: float = 1.0
