extends Control
## Main menu with entrance and hover animations.

@onready var _glow_top: ColorRect = $GlowTop
@onready var _glow_bottom: ColorRect = $GlowBottom
@onready var _title_wrap: Control = $Center/VBox/TitleWrap
@onready var _title_glow: Label = $Center/VBox/TitleWrap/TitleGlow
@onready var _subtitle: Label = $Center/VBox/Subtitle
@onready var _start_button: Button = $Center/VBox/StartButton
@onready var _settings_button: Button = $Center/VBox/SettingsButton
@onready var _quit_button: Button = $Center/VBox/QuitButton

var _ambient_tween: Tween = null


func _ready() -> void:
	MenuStyle.style_button(_start_button, Color(0.18, 0.55, 0.95), Color(0.28, 0.72, 1.0))
	MenuStyle.style_button(_settings_button, Color(0.22, 0.38, 0.62), Color(0.3, 0.5, 0.78))
	MenuStyle.style_button(_quit_button, Color(0.42, 0.14, 0.18), Color(0.62, 0.2, 0.24))

	_start_button.pressed.connect(_on_start_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	for button: Button in [_start_button, _settings_button, _quit_button]:
		MenuStyle.hook_button_hover(button, self)

	_play_entrance()
	_start_ambient_motion()


func _play_entrance() -> void:
	modulate.a = 0.0
	_title_wrap.scale = Vector2(0.72, 0.72)
	_title_wrap.modulate.a = 0.0
	_subtitle.modulate.a = 0.0
	for button: Button in [_start_button, _settings_button, _quit_button]:
		button.scale = Vector2(0.85, 0.85)
		button.modulate.a = 0.0

	var intro := create_tween().set_parallel(true)
	intro.tween_property(self, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	intro.tween_property(_title_wrap, "modulate:a", 1.0, 0.7).set_delay(0.08)
	intro.tween_property(_title_wrap, "scale", Vector2.ONE, 0.75).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	intro.tween_property(_subtitle, "modulate:a", 1.0, 0.55).set_delay(0.28)
	intro.tween_property(_start_button, "modulate:a", 1.0, 0.45).set_delay(0.42)
	intro.tween_property(_start_button, "scale", Vector2.ONE, 0.55).set_delay(0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	intro.tween_property(_settings_button, "modulate:a", 1.0, 0.45).set_delay(0.5)
	intro.tween_property(_settings_button, "scale", Vector2.ONE, 0.55).set_delay(0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	intro.tween_property(_quit_button, "modulate:a", 1.0, 0.45).set_delay(0.58)
	intro.tween_property(_quit_button, "scale", Vector2.ONE, 0.55).set_delay(0.58).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _start_ambient_motion() -> void:
	if _ambient_tween != null and _ambient_tween.is_valid():
		_ambient_tween.kill()

	_ambient_tween = create_tween().set_loops()
	_ambient_tween.tween_property(_glow_top, "modulate:a", 0.55, 2.4).set_trans(Tween.TRANS_SINE)
	_ambient_tween.tween_property(_glow_top, "modulate:a", 0.25, 2.4).set_trans(Tween.TRANS_SINE)
	_ambient_tween.parallel().tween_property(_glow_bottom, "modulate:a", 0.42, 2.8).set_trans(Tween.TRANS_SINE)
	_ambient_tween.parallel().tween_property(_glow_bottom, "modulate:a", 0.18, 2.8).set_trans(Tween.TRANS_SINE)

	var base_y := _title_wrap.position.y
	var title_float := create_tween().set_loops()
	title_float.tween_method(
		func(offset_y: float) -> void: _title_wrap.position.y = base_y + offset_y,
		-6.0, 6.0, 1.8
	).set_trans(Tween.TRANS_SINE)
	title_float.tween_method(
		func(offset_y: float) -> void: _title_wrap.position.y = base_y + offset_y,
		6.0, -6.0, 1.8
	).set_trans(Tween.TRANS_SINE)

	var glow_pulse := create_tween().set_loops()
	glow_pulse.tween_property(_title_glow, "modulate:a", 0.65, 1.2).set_trans(Tween.TRANS_SINE)
	glow_pulse.tween_property(_title_glow, "modulate:a", 0.25, 1.2).set_trans(Tween.TRANS_SINE)


func _on_start_pressed() -> void:
	_set_buttons_enabled(false)
	var exit := create_tween().set_parallel(true)
	exit.tween_property(self, "modulate:a", 0.0, 0.35)
	exit.tween_property(_title_wrap, "scale", Vector2(1.08, 1.08), 0.35).set_trans(Tween.TRANS_SINE)
	exit.chain().tween_callback(func() -> void: GameManager.change_state(GameManager.GameState.HUB))


func _on_settings_pressed() -> void:
	GameManager.open_settings()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _set_buttons_enabled(enabled: bool) -> void:
	_start_button.disabled = not enabled
	_settings_button.disabled = not enabled
	_quit_button.disabled = not enabled
