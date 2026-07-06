class_name HealthComponent
extends Node
## Reusable health pool. Attach to any entity (player, enemy).

signal died
signal health_changed(current: int, maximum: int)
signal damaged(amount: int, source: Node)

@export var max_hp: int = 100
var current_hp: int = 100


func _ready() -> void:
	current_hp = max_hp


func take_damage(amount: int, source: Node = null) -> void:
	if current_hp <= 0:
		return
	current_hp = maxi(0, current_hp - amount)
	health_changed.emit(current_hp, max_hp)
	damaged.emit(amount, source)
	EventBus.damage_dealt.emit(source, get_parent(), amount)
	if current_hp <= 0:
		died.emit()


func heal(amount: int) -> void:
	current_hp = mini(max_hp, current_hp + amount)
	health_changed.emit(current_hp, max_hp)


func is_alive() -> bool:
	return current_hp > 0
