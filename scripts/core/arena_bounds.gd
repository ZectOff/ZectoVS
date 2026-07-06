extends StaticBody2D
## Invisible arena walls that block player and enemies.

const WALL_THICKNESS := 32.0


func _ready() -> void:
	_build_walls()


func _build_walls() -> void:
	var w := ArenaConfig.WIDTH
	var h := ArenaConfig.HEIGHT
	var t := WALL_THICKNESS

	_add_wall(Rect2(-t, -t, w + t * 2.0, t))              # top
	_add_wall(Rect2(-t, h, w + t * 2.0, t))               # bottom
	_add_wall(Rect2(-t, 0.0, t, h))                        # left
	_add_wall(Rect2(w, 0.0, t, h))                         # right


func _add_wall(rect: Rect2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = rect.position + rect.size * 0.5
	add_child(col)
