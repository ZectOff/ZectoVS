extends Node
## Handles local save/load with per-PC profile and settings persistence.

const SAVE_DIR := "user://saves/"
const LEGACY_SAVE_FILE := "save_slot_0.json"
const CURRENT_SAVE_VERSION := 2

const REBINDABLE_ACTIONS: Array[String] = [
	"move_up",
	"move_down",
	"move_left",
	"move_right",
]

var _data: Dictionary = {}
var _profile_id: String = ""


func _ready() -> void:
	_ensure_save_dir()
	_profile_id = _resolve_profile_id()
	_migrate_legacy_save_if_needed()
	load_game()
	apply_settings()


func _resolve_profile_id() -> String:
	var unique_id: String = OS.get_unique_id()
	if unique_id.is_empty():
		unique_id = "default"
	return unique_id


func get_profile_id() -> String:
	return _profile_id


func get_save_path() -> String:
	return SAVE_DIR + "profile_%s.json" % _profile_id.md5_text().substr(0, 16)


func _ensure_save_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func _migrate_legacy_save_if_needed() -> void:
	var profile_path := get_save_path()
	if FileAccess.file_exists(profile_path):
		return
	var legacy_path := SAVE_DIR + LEGACY_SAVE_FILE
	if not FileAccess.file_exists(legacy_path):
		return
	DirAccess.copy_absolute(legacy_path, profile_path)


func get_default_data() -> Dictionary:
	return {
		"save_version": CURRENT_SAVE_VERSION,
		"profile_id": _profile_id,
		"meta": {
			"total_runs": 0,
			"total_kills": 0,
			"gold": 0,
			"unlocked_perks": [],
			"unlocked_weapons": [],
		},
		"player": {
			"level": 1,
			"xp": 0,
			"hp_bonus": 0,
			"damage_bonus": 0,
		},
		"quests": {},
		"settings": {
			"master_volume": 1.0,
			"sfx_volume": 1.0,
			"music_volume": 1.0,
			"fullscreen": true,
			"show_fps": false,
			"max_fps": 0,
			"keybinds": {},
		},
	}


func save_game() -> bool:
	_data["save_version"] = CURRENT_SAVE_VERSION
	_data["profile_id"] = _profile_id
	var path := get_save_path()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: failed to open %s for writing" % path)
		return false
	file.store_string(JSON.stringify(_data, "\t"))
	return true


func load_game() -> bool:
	var path := get_save_path()
	if not FileAccess.file_exists(path):
		_data = get_default_data()
		return false

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_data = get_default_data()
		return false

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SaveManager: corrupt save file")
		_data = get_default_data()
		return false

	_data = _migrate(parsed)
	return true


func get_data() -> Dictionary:
	return _data


func get_settings() -> Dictionary:
	return _data.get("settings", get_default_data()["settings"]).duplicate(true)


func update_settings(patch: Dictionary) -> void:
	var settings: Dictionary = get_settings()
	settings.merge(patch, true)
	_data["settings"] = settings
	save_game()
	apply_settings()


func get_save_meta() -> Dictionary:
	return _data.get("meta", {})


func get_player() -> Dictionary:
	return _data.get("player", {})


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	var meta: Dictionary = _data.get("meta", {})
	meta["gold"] = meta.get("gold", 0) + amount
	_data["meta"] = meta
	EventBus.gold_changed.emit(meta["gold"])
	save_game()


func record_run_end(kills: int, _victory: bool) -> void:
	var meta: Dictionary = _data.get("meta", {})
	meta["total_runs"] = meta.get("total_runs", 0) + 1
	meta["total_kills"] = meta.get("total_kills", 0) + kills
	_data["meta"] = meta
	save_game()


func apply_settings() -> void:
	var settings: Dictionary = get_settings()
	_apply_audio_settings(settings)
	_apply_display_settings(settings)
	_apply_keybind_settings(settings)
	EventBus.settings_changed.emit()


func is_show_fps_enabled() -> bool:
	return bool(get_settings().get("show_fps", false))


func get_action_display_name(action: String) -> String:
	match action:
		"move_up":
			return "Вверх"
		"move_down":
			return "Вниз"
		"move_left":
			return "Влево"
		"move_right":
			return "Вправо"
		_:
			return action


func get_action_key_label(action: String) -> String:
	if not InputMap.has_action(action):
		return "—"
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	for event: InputEvent in events:
		if event is InputEventKey:
			return event.as_text_physical_keycode()
	return "—"


func rebind_action(action: String, event: InputEventKey) -> void:
	if not REBINDABLE_ACTIONS.has(action):
		return
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	var keybinds: Dictionary = get_settings().get("keybinds", {})
	keybinds[action] = _serialize_input_event(event)
	update_settings({"keybinds": keybinds})


func _apply_audio_settings(settings: Dictionary) -> void:
	_set_bus_volume("Master", float(settings.get("master_volume", 1.0)))
	_set_bus_volume("SFX", float(settings.get("sfx_volume", 1.0)))
	_set_bus_volume("Music", float(settings.get("music_volume", 1.0)))


func _set_bus_volume(bus_name: String, linear_volume: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped: float = clampf(linear_volume, 0.0, 1.0)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.0001)))


func _apply_display_settings(settings: Dictionary) -> void:
	var use_fullscreen: bool = settings.get("fullscreen", true)
	if use_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1920, 1080))
		DisplayServer.window_set_position(
			DisplayServer.screen_get_size() / 2 - Vector2i(960, 540)
		)

	const MAX_ALLOWED_FPS := 1000
	var refresh_rate: int = int(round(DisplayServer.screen_get_refresh_rate()))
	if refresh_rate <= 0:
		refresh_rate = 60
	var configured_fps: int = int(settings.get("max_fps", 0))
	var target_fps: int = configured_fps if configured_fps > 0 else refresh_rate
	Engine.max_fps = clampi(target_fps, 1, MAX_ALLOWED_FPS)


func _apply_keybind_settings(settings: Dictionary) -> void:
	var keybinds: Dictionary = settings.get("keybinds", {})
	for action: String in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		if not keybinds.has(action):
			continue
		var event: InputEvent = _deserialize_input_event(keybinds[action])
		if event == null:
			continue
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, event)


func _serialize_input_event(event: InputEventKey) -> Dictionary:
	return {
		"type": "key",
		"physical_keycode": event.physical_keycode,
	}


func _deserialize_input_event(data: Variant) -> InputEvent:
	if typeof(data) != TYPE_DICTIONARY:
		return null
	if data.get("type", "") != "key":
		return null
	var event := InputEventKey.new()
	event.physical_keycode = int(data.get("physical_keycode", 0))
	return event


func _migrate(raw: Dictionary) -> Dictionary:
	var data := get_default_data()
	for key in data.keys():
		if raw.has(key):
			if typeof(data[key]) == TYPE_DICTIONARY and typeof(raw[key]) == TYPE_DICTIONARY:
				var merged: Dictionary = data[key].duplicate(true)
				merged.merge(raw[key], true)
				data[key] = merged
			else:
				data[key] = raw[key]
	data["save_version"] = CURRENT_SAVE_VERSION
	data["profile_id"] = _profile_id
	return data
