extends Control
## Sanctuary hub between runs — styled like the main menu.

@onready var _glow_top: ColorRect = $GlowTop
@onready var _glow_bottom: ColorRect = $GlowBottom
@onready var _title_wrap: Control = $Center/VBox/TitleWrap
@onready var _title_glow: Label = $Center/VBox/TitleWrap/TitleGlow
@onready var _gold_label: Label = $Center/VBox/GoldLabel
@onready var _start_run_button: Button = $Center/VBox/StartRunButton
@onready var _settings_button: Button = $Center/VBox/SettingsButton
@onready var _back_button: Button = $Center/VBox/BackButton

var _ambient_tween: Tween = null


func _ready() -> void:
	MenuStyle.style_button(_start_run_button, Color(0.18, 0.55, 0.95), Color(0.28, 0.72, 1.0))
	MenuStyle.style_button(_settings_button, Color(0.22, 0.38, 0.62), Color(0.3, 0.5, 0.78))
	MenuStyle.style_button(_back_button, Color(0.42, 0.14, 0.18), Color(0.62, 0.2, 0.24))

	_start_run_button.pressed.connect(_on_start_run_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_back_button.pressed.connect(_on_back_pressed)
	for button: Button in [_start_run_button, _settings_button, _back_button]:
		MenuStyle.hook_button_hover(button, self)

	_update_gold_label()
	EventBus.gold_changed.connect(func(_amount: int) -> void: _update_gold_label())
	_play_entrance()
	_start_ambient_motion()


func _update_gold_label() -> void:
	var gold: int = SaveManager.get_save_meta().get("gold", 0)
	_gold_label.text = "Монеты: %d" % gold


func _on_start_run_pressed() -> void:
	_start_run_button.disabled = true
	_settings_button.disabled = true
	_back_button.disabled = true
	var exit := create_tween().set_parallel(true)
	exit.tween_property(self, "modulate:a", 0.0, 0.35)
	exit.tween_property(_title_wrap, "scale", Vector2(1.06, 1.06), 0.35)
	exit.chain().tween_callback(func() -> void: GameManager.start_run())


func _on_settings_pressed() -> void:
	GameManager.open_settings()


func _on_back_pressed() -> void:
	_start_run_button.disabled = true
	_settings_button.disabled = true
	_back_button.disabled = true
	var exit := create_tween().set_parallel(true)
	exit.tween_property(self, "modulate:a", 0.0, 0.35)
	exit.chain().tween_callback(func() -> void: GameManager.return_to_main_menu())


func _play_entrance() -> void:
	modulate.a = 0.0
	_title_wrap.scale = Vector2(0.82, 0.82)
	_title_wrap.modulate.a = 0.0
	_gold_label.modulate.a = 0.0
	for button: Button in [_start_run_button, _settings_button, _back_button]:
		button.scale = Vector2(0.85, 0.85)
		button.modulate.a = 0.0

	var intro := create_tween().set_parallel(true)
	intro.tween_property(self, "modulate:a", 1.0, 0.5)
	intro.tween_property(_title_wrap, "modulate:a", 1.0, 0.65).set_delay(0.06)
	intro.tween_property(_title_wrap, "scale", Vector2.ONE, 0.7).set_delay(0.06).set_trans(Tween.TRANS_BACK)
	intro.tween_property(_gold_label, "modulate:a", 1.0, 0.45).set_delay(0.22)
	intro.tween_property(_start_run_button, "modulate:a", 1.0, 0.4).set_delay(0.34)
	intro.tween_property(_start_run_button, "scale", Vector2.ONE, 0.45).set_delay(0.34).set_trans(Tween.TRANS_BACK)
	intro.tween_property(_settings_button, "modulate:a", 1.0, 0.4).set_delay(0.42)
	intro.tween_property(_settings_button, "scale", Vector2.ONE, 0.45).set_delay(0.42).set_trans(Tween.TRANS_BACK)
	intro.tween_property(_back_button, "modulate:a", 1.0, 0.4).set_delay(0.5)
	intro.tween_property(_back_button, "scale", Vector2.ONE, 0.45).set_delay(0.5).set_trans(Tween.TRANS_BACK)


func _start_ambient_motion() -> void:
	_ambient_tween = create_tween().set_loops()
	_ambient_tween.tween_property(_glow_top, "modulate:a", 0.5, 2.2).set_trans(Tween.TRANS_SINE)
	_ambient_tween.tween_property(_glow_top, "modulate:a", 0.22, 2.2).set_trans(Tween.TRANS_SINE)
	_ambient_tween.parallel().tween_property(_glow_bottom, "modulate:a", 0.38, 2.6).set_trans(Tween.TRANS_SINE)
	_ambient_tween.parallel().tween_property(_glow_bottom, "modulate:a", 0.16, 2.6).set_trans(Tween.TRANS_SINE)

	var base_y := _title_wrap.position.y
	var title_float := create_tween().set_loops()
	title_float.tween_method(
		func(offset_y: float) -> void: _title_wrap.position.y = base_y + offset_y,
		-5.0, 5.0, 1.7
	).set_trans(Tween.TRANS_SINE)
	title_float.tween_method(
		func(offset_y: float) -> void: _title_wrap.position.y = base_y + offset_y,
		5.0, -5.0, 1.7
	).set_trans(Tween.TRANS_SINE)

	var glow_pulse := create_tween().set_loops()
	glow_pulse.tween_property(_title_glow, "modulate:a", 0.6, 1.1).set_trans(Tween.TRANS_SINE)
	glow_pulse.tween_property(_title_glow, "modulate:a", 0.22, 1.1).set_trans(Tween.TRANS_SINE)
