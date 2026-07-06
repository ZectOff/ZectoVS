class_name HurtboxComponent
extends Area2D
## Receives damage from hitboxes. Place on entities that can be hurt.

signal hit_received(damage: int, source: Node)

@export var team: String = "neutral"


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if not area.has_method("get_damage"):
		return
	var source: Node = area.get_parent()
	if source == get_parent():
		return
	var damage: int = area.get_damage()
	hit_received.emit(damage, source)
