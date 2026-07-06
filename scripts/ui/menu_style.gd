class_name MenuStyle
extends RefCounted
## Shared styling helpers for main menu, hub, settings, and game over screens.

const BUTTON_SIZE := Vector2(400, 68)
const BUTTON_FONT_SIZE := 28

const BG_COLOR := Color(0.06, 0.07, 0.14, 1.0)
const GLOW_TOP_COLOR := Color(0.12, 0.22, 0.55, 0.45)
const GLOW_BOTTOM_COLOR := Color(0.45, 0.1, 0.28, 0.4)


static func style_button(button: Button, base: Color, hover: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = base
	normal.set_corner_radius_all(14)
	normal.set_border_width_all(2)
	normal.border_color = base.lightened(0.22)
	normal.shadow_color = Color(0, 0, 0, 0.45)
	normal.shadow_size = 8
	normal.shadow_offset = Vector2(0, 4)

	var hovered := normal.duplicate() as StyleBoxFlat
	hovered.bg_color = hover
	hovered.border_color = hover.lightened(0.28)
	hovered.shadow_size = 12

	var pressed := hovered.duplicate() as StyleBoxFlat
	pressed.bg_color = base.darkened(0.12)
	pressed.shadow_size = 4
	pressed.shadow_offset = Vector2(0, 2)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hovered)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hovered)
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	button.custom_minimum_size = BUTTON_SIZE
	button.pivot_offset = BUTTON_SIZE * 0.5


static func hook_button_hover(button: Button, host: Node) -> void:
	button.mouse_entered.connect(func() -> void: _tween_button_scale(button, host, true))
	button.mouse_exited.connect(func() -> void: _tween_button_scale(button, host, false))


static func _tween_button_scale(button: Button, host: Node, entered: bool) -> void:
	var target_scale := Vector2(1.05, 1.05) if entered else Vector2.ONE
	var tween := host.create_tween()
	tween.tween_property(button, "scale", target_scale, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func style_panel(panel: PanelContainer, border: Color = Color(0.42, 0.58, 0.95, 0.75)) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.14, 0.94)
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.shadow_color = Color(0.15, 0.35, 0.85, 0.35)
	style.shadow_size = 18
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", style)
