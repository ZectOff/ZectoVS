extends Node
## Root scene. Owns the state scene container and persistent systems.

@onready var scene_container: Node = $SceneContainer
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var level_up_menu: CanvasLayer = $LevelUpMenu
@onready var mythic_chest_menu: CanvasLayer = $MythicChestMenu
@onready var game_over_menu: CanvasLayer = $GameOverMenu
@onready var settings_menu: CanvasLayer = $SettingsMenu


func _ready() -> void:
	GameManager.register_scene_container(scene_container)
	GameManager.register_overlays(
		pause_menu,
		level_up_menu,
		mythic_chest_menu,
		game_over_menu,
		settings_menu
	)
