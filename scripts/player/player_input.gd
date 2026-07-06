extends Node
## Reads local input and converts it to GameCommands for the player.

@export var player: CharacterBody2D


func _process(_delta: float) -> void:
	if GameManager.is_run_paused():
		return
	if player == null:
		return
	if player.has_method("is_dead") and player.is_dead():
		return

	var direction := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	player.set_move_direction(direction)
