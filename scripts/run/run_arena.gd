extends Node2D
## Survivor run arena. Spawns player, enemies, and tracks XP.

@onready var spawn_system: SpawnSystem = $SpawnSystem
@onready var xp_system: XpSystem = $XpSystem
@onready var difficulty_system: Node = $DifficultySystem
@onready var player_spawn: Marker2D = $PlayerSpawn
@onready var run_hud: Control = $HUD/RunHUD
@onready var _camera: Camera2D = $Camera2D
@onready var _vision_fog: CanvasLayer = $VisionFog

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const TEST_WAVE := preload("res://data/waves/wave_01.tres")

var _player: CharacterBody2D = null
var _kill_count: int = 0
var _death_position: Vector2 = ArenaConfig.CENTER
var _emergence_spawn_position: Variant = null


func _ready() -> void:
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.player_died.connect(_on_player_died)
	_spawn_player()
	xp_system.reset()
	difficulty_system.reset()
	run_hud.setup(xp_system)
	if GameManager.level_up_menu:
		GameManager.level_up_menu.configure(_player, xp_system)

	_emergence_spawn_position = GameManager.consume_emergence_position()
	if _emergence_spawn_position is Vector2:
		_setup_for_emergence(_emergence_spawn_position)
		await _run_emergence_sequence()
	else:
		EventBus.run_started.emit()
		_start_run()


func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate()
	_player.global_position = ArenaConfig.CENTER
	add_child(_player)
	$PlayerInput.player = _player
	_camera.bind_player(_player)
	if _vision_fog and _vision_fog.has_method("bind_player"):
		_vision_fog.bind_player(_player)
	run_hud.call_deferred("bind_player", _player)
	GameManager.call_deferred("restore_run_upgrades", _player)


func _setup_for_emergence(position: Vector2) -> void:
	GameManager.set_run_paused(true)
	_death_position = position
	_player.global_position = position
	_camera.set_follow_while_paused(true)
	_camera.begin_cinematic_focus(position, Vector2(1.52, 1.52))
	_player.scale = Vector2.ZERO
	_player.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if _player.has_method("prepare_black_hole_emergence"):
		_player.prepare_black_hole_emergence()


func _run_emergence_sequence() -> void:
	await play_emergence_intro()


func play_emergence_intro() -> void:
	var position: Vector2 = ArenaConfig.CENTER
	if _emergence_spawn_position is Vector2:
		position = _emergence_spawn_position
	elif _death_position != Vector2.ZERO:
		position = _death_position
	_emergence_spawn_position = null

	_camera.set_follow_while_paused(true)
	await BlackHoleRestart.play_emergence(self, position, _player, _camera)
	_camera.end_cinematic()
	_camera.set_follow_while_paused(false)
	_camera.snap_to_target()

	if _player.has_method("finish_black_hole_emergence"):
		_player.finish_black_hole_emergence()

	EventBus.run_started.emit()
	_start_run()
	GameManager.set_run_paused(false)
	GameManager.notify_run_emergence_finished()


func _start_run() -> void:
	spawn_system.start(_player, TEST_WAVE)


func _on_enemy_killed(_enemy: Node, _xp: int) -> void:
	_kill_count += 1
	if difficulty_system:
		difficulty_system.try_spawn_boss_if_ready()


func _on_player_died(player_node: Node) -> void:
	GameManager.set_run_paused(true)
	spawn_system.stop()
	_freeze_enemies()
	if player_node is Node2D:
		_death_position = (player_node as Node2D).global_position
	if GameManager.game_over_menu and GameManager.game_over_menu.has_method("begin_death_sequence"):
		GameManager.game_over_menu.begin_death_sequence(player_node, _kill_count)


func play_black_hole_consumption() -> void:
	await BlackHoleRestart.play_consumption(self, _death_position, _camera)


func _freeze_enemies() -> void:
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		if node is CharacterBody2D:
			var body := node as CharacterBody2D
			body.velocity = Vector2.ZERO
			body.set_physics_process(false)
