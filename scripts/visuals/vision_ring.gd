extends Node2D
## Subtle world-space ring marking the vision radius edge.

const RING_COLOR := Color(0.82, 0.9, 1.0, 0.18)
const RING_WIDTH := 2.0
const SEGMENTS := 72


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null or not parent_node.has_method("get_vision_radius"):
		return
	var radius: float = parent_node.get_vision_radius()
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, SEGMENTS, RING_COLOR, RING_WIDTH, true)
