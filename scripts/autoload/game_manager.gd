extends Node
## Central game flow controller. Manages high-level state transitions.

enum GameState {
	BOOT,
	MAIN_MENU,
	HUB,
	RUN,
	PAUSED,
	GAME_OVER,
}

const STATE_SCENES: Dictionary = {
	GameState.MAIN_MENU: "res://scenes/ui/main_menu.tscn",
	GameState.HUB: "res://scenes/hub/hub.tscn",
	GameState.RUN: "res://scenes/run/run_arena.tscn",
}

signal run_emergence_finished

var current_state: GameState = GameState.BOOT
var previous_state: GameState = GameState.BOOT
var run_paused: bool = false

var pause_menu: CanvasLayer = null
var level_up_menu: CanvasLayer = null
var mythic_chest_menu: CanvasLayer = null
var game_over_menu: CanvasLayer = null
var settings_menu: CanvasLayer = null

var _pending_emergence_position: Variant = null
var _saved_run_upgrades: Dictionary = {}

@onready var _scene_container: Node = null


func _ready() -> void:
	call_deferred("_enter_boot")


func register_scene_container(container: Node) -> void:
	_scene_container = container


func register_overlays(
	pause: CanvasLayer,
	level_up: CanvasLayer,
	mythic_chest: CanvasLayer = null,
	game_over: CanvasLayer = null,
	settings: CanvasLayer = null
) -> void:
	pause_menu = pause
	level_up_menu = level_up
	mythic_chest_menu = mythic_chest
	game_over_menu = game_over
	settings_menu = settings


func set_run_paused(paused: bool) -> void:
	run_paused = paused


func is_run_paused() -> bool:
	return run_paused


func is_game_over_open() -> bool:
	return game_over_menu != null \
		and game_over_menu.has_method("is_open") \
		and game_over_menu.is_open()


func is_settings_open() -> bool:
	return settings_menu != null \
		and settings_menu.has_method("is_open") \
		and settings_menu.is_open()


func change_state(new_state: GameState) -> void:
	if new_state == current_state:
		return

	if not (_pending_emergence_position is Vector2):
		set_run_paused(false)
	previous_state = current_state
	var old_state := current_state
	current_state = new_state

	EventBus.game_state_changed.emit(old_state, new_state)
	_load_state_scene(new_state)


func start_run() -> void:
	clear_saved_run_upgrades()
	prepare_restart_emergence(ArenaConfig.CENTER)
	if current_state == GameState.RUN:
		reload_run()
	else:
		change_state(GameState.RUN)


func restart_run() -> void:
	set_run_paused(false)
	reload_run()


func reload_run() -> void:
	_close_run_overlays()
	if current_state != GameState.RUN:
		change_state(GameState.RUN)
		return
	_load_state_scene(GameState.RUN)
	await get_tree().process_frame


func prepare_restart_emergence(position: Vector2) -> void:
	_pending_emergence_position = position
	set_run_paused(true)


func consume_emergence_position() -> Variant:
	var position: Variant = _pending_emergence_position
	_pending_emergence_position = null
	return position


func notify_run_emergence_finished() -> void:
	run_emergence_finished.emit()


func save_run_upgrades(player: Node) -> void:
	if player != null and player.has_method("export_run_state"):
		_saved_run_upgrades = player.export_run_state()


func restore_run_upgrades(player: Node) -> void:
	if _saved_run_upgrades.is_empty() or player == null:
		return
	if player.has_method("import_run_state"):
		player.import_run_state(_saved_run_upgrades)
	EventBus.player_stats_changed.emit()


func clear_saved_run_upgrades() -> void:
	_saved_run_upgrades = {}


func _close_run_overlays() -> void:
	if pause_menu and pause_menu.has_method("_force_close"):
		pause_menu._force_close()
	if level_up_menu and level_up_menu.has_method("_force_close"):
		level_up_menu._force_close()
	if mythic_chest_menu and mythic_chest_menu.has_method("_force_close"):
		mythic_chest_menu._force_close()


func get_run_arena() -> Node:
	if _scene_container == null:
		return null
	for child in _scene_container.get_children():
		if child is Node2D and child.has_method("play_black_hole_consumption"):
			return child
	return null


func return_to_hub() -> void:
	set_run_paused(false)
	clear_saved_run_upgrades()
	change_state(GameState.HUB)


func return_to_main_menu() -> void:
	set_run_paused(false)
	clear_saved_run_upgrades()
	_pending_emergence_position = null
	_close_run_overlays()
	if pause_menu and pause_menu.has_method("_force_close"):
		pause_menu._force_close()
	if game_over_menu and game_over_menu.has_method("_force_close"):
		game_over_menu._force_close()
	if settings_menu and settings_menu.has_method("close"):
		settings_menu.close()
	change_state(GameState.MAIN_MENU)


func open_settings() -> void:
	if settings_menu and settings_menu.has_method("open"):
		settings_menu.open()


func _enter_boot() -> void:
	change_state(GameState.MAIN_MENU)


func _load_state_scene(state: GameState) -> void:
	if _scene_container == null:
		return
	if not STATE_SCENES.has(state):
		return

	for child in _scene_container.get_children():
		child.queue_free()

	var scene_path: String = STATE_SCENES[state]
	var packed: PackedScene = load(scene_path)
	if packed:
		_scene_container.add_child(packed.instantiate())
