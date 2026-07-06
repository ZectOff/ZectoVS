extends Node2D
## Layered character visuals with subtle idle bob.

@export var bob_amount: float = 2.0
@export var bob_speed: float = 3.0
@export var bob_when_idle_only: bool = true

signal death_animation_finished

var _time: float = 0.0
var _is_moving: bool = false
var _death_playing: bool = false


func _process(delta: float) -> void:
	if _death_playing:
		return
	if bob_when_idle_only and _is_moving:
		position.y = move_toward(position.y, 0.0, 12.0 * delta)
		return
	_time += delta
	position.y = sin(_time * bob_speed) * bob_amount


func set_moving(moving: bool) -> void:
	_is_moving = moving


func set_facing(direction: Vector2) -> void:
	if _death_playing:
		return
	if direction.x < -0.1:
		scale.x = -absf(scale.x)
	elif direction.x > 0.1:
		scale.x = absf(scale.x)


func play_death() -> void:
	if _death_playing:
		return
	_death_playing = true
	set_process(false)
	position.y = 0.0

	var player := get_parent() as Node2D
	var wound := create_tween()
	modulate = Color(1.6, 0.35, 0.35, 1.0)
	wound.tween_property(self, "modulate", Color(1.0, 0.55, 0.55, 1.0), 0.28).set_trans(Tween.TRANS_SINE)
	await wound.finished

	var fall_dir: float = signf(scale.x if scale.x != 0.0 else 1.0)
	var fall := create_tween().set_parallel(true)
	fall.tween_property(self, "rotation", PI * 0.5 * fall_dir, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	fall.tween_property(self, "position:y", 20.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall.finished

	if player != null:
		_spawn_death_blood(player.global_position, player)

	await get_tree().create_timer(0.85).timeout
	modulate = Color(0.75, 0.75, 0.8, 0.85)
	death_animation_finished.emit()


func _spawn_death_blood(world_pos: Vector2, from_node: Node) -> void:
	BloodSplatter.spawn_at(world_pos, from_node)
	for i in 3:
		await get_tree().create_timer(0.18).timeout
		var offset := Vector2(randf_range(-28.0, 28.0), randf_range(-12.0, 18.0))
		BloodSplatter.spawn_at(world_pos + offset, from_node)
