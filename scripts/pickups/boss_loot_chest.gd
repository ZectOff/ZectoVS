extends Node2D
## Boss loot chest — falls from sky, opens mythic upgrade menu on approach.

const FALL_HEIGHT := 520.0
const FALL_DURATION := 0.42
const LAND_SQUASH := Vector2(1.25, 0.72)
const REST_SCALE := Vector2(3.4, 3.4)
const OPEN_RANGE := 150.0

@onready var _chest: Sprite2D = $Chest
@onready var _star: Sprite2D = $StarStreak

var _landed: bool = false
var _opened: bool = false


func _ready() -> void:
	z_index = 21
	_chest.scale = Vector2.ZERO
	_star.modulate.a = 0.0
	call_deferred("_play_fall_animation")


func _physics_process(_delta: float) -> void:
	if not _landed or _opened:
		return
	if GameManager.is_run_paused():
		return
	var player := _get_player()
	if player == null:
		return
	if global_position.distance_to(player.global_position) <= OPEN_RANGE:
		_open_chest(player)


func _play_fall_animation() -> void:
	var land_pos := global_position
	global_position = land_pos + Vector2(0.0, -FALL_HEIGHT)

	_star.modulate.a = 1.0
	_star.scale = Vector2(2.8, 2.8)
	_star.position = Vector2(0.0, -28.0)

	var fall_tween := create_tween()
	fall_tween.set_parallel(true)
	fall_tween.tween_property(self, "global_position", land_pos, FALL_DURATION)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall_tween.tween_property(_star, "modulate:a", 0.85, FALL_DURATION * 0.35)
	fall_tween.tween_property(_star, "modulate:a", 0.0, FALL_DURATION * 0.65)\
		.set_delay(FALL_DURATION * 0.35)

	await fall_tween.finished
	_on_landed(land_pos)


func _on_landed(land_pos: Vector2) -> void:
	_landed = true
	global_position = land_pos
	_star.visible = false

	_chest.scale = LAND_SQUASH
	_chest.modulate = Color(1.15, 1.1, 1.0, 1.0)

	var impact := create_tween()
	impact.tween_property(_chest, "scale", REST_SCALE * 1.08, 0.12)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	impact.tween_property(_chest, "scale", REST_SCALE, 0.18)\
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	impact.parallel().tween_property(_chest, "modulate", Color.WHITE, 0.2)

	_spawn_impact_burst(land_pos)
	_start_idle_glow()


func _open_chest(player: CharacterBody2D) -> void:
	if _opened:
		return
	_opened = true

	var pop := create_tween()
	pop.tween_property(_chest, "scale", REST_SCALE * 1.18, 0.1)
	pop.tween_property(_chest, "scale", REST_SCALE * 0.95, 0.12)

	if GameManager.mythic_chest_menu:
		if not GameManager.mythic_chest_menu.session_finished.is_connected(_on_mythic_session_finished):
			GameManager.mythic_chest_menu.session_finished.connect(_on_mythic_session_finished)
		GameManager.mythic_chest_menu.open_for_player(player)
	else:
		queue_free()


func _on_mythic_session_finished() -> void:
	queue_free()


func _get_player() -> Node2D:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	return players[0] as Node2D


func _spawn_impact_burst(world_pos: Vector2) -> void:
	var vfx: Node = get_tree().get_first_node_in_group("vfx_container")
	if vfx == null:
		return

	for i in 4:
		var spark := Sprite2D.new()
		spark.texture = _star.texture
		spark.global_position = world_pos
		spark.scale = Vector2(1.6, 1.6)
		spark.modulate = Color(1.0, 0.95, 0.6, 0.9)
		spark.z_index = 24
		vfx.add_child(spark)

		var angle := (TAU / 4.0) * i + randf_range(-0.2, 0.2)
		var offset := Vector2.RIGHT.rotated(angle) * randf_range(36.0, 72.0)
		var tween := spark.create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "global_position", world_pos + offset, 0.35)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "modulate:a", 0.0, 0.35)
		tween.tween_property(spark, "scale", Vector2(0.4, 0.4), 0.35)
		tween.finished.connect(spark.queue_free)


func _start_idle_glow() -> void:
	var glow := create_tween()
	glow.set_loops()
	glow.tween_property(_chest, "modulate", Color(1.08, 1.04, 0.92, 1.0), 0.7)
	glow.tween_property(_chest, "modulate", Color.WHITE, 0.7)
