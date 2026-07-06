class_name HitboxComponent
extends Area2D
## Deals damage on contact. Used by projectiles and melee attacks.

@export var damage: int = 10
@export var team: String = "neutral"
@export var lifetime: float = 2.0

var _source: Node = null


func setup(source: Node, dmg: int = -1) -> void:
	_source = source
	if dmg >= 0:
		damage = dmg
	if lifetime > 0.0:
		get_tree().create_timer(lifetime).timeout.connect(queue_free)


func get_damage() -> int:
	return damage


func get_source() -> Node:
	return _source
