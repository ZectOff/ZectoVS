extends Node2D
class_name ProjectileBakeCanvas
## Temporary canvas used to bake projectile animation frames.

var anim_time: float = 0.0
var is_ricochet: bool = false


func _draw() -> void:
	ProjectileDrawHelper.draw_bolt(self, anim_time, is_ricochet)
