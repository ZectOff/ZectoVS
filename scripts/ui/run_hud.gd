extends Control
## In-run HUD: HP + XP bars, kills, difficulty, player stats.

const HP_BAR_WIDTH := 120.0
const HP_BAR_HEIGHT := 14.0

@onready var _hp_fill: ColorRect = $TopLeft/BarsRow/HpBlock/HpFrame/Margin/Track/HpFill
@onready var _hp_bg: ColorRect = $TopLeft/BarsRow/HpBlock/HpFrame/Margin/Track/HpBg
@onready var _hp_label: Label = $TopLeft/BarsRow/HpBlock/HpValue
@onready var _hp_block: Control = $TopLeft/BarsRow/HpBlock
@onready var _xp_widget: Control = $TopLeft/BarsRow/XpBarWidget
@onready var _kill_label: Label = $TopLeft/StatsPanel/Margin/VBox/HeaderRow/KillLabel
@onready var _tier_badge: PanelContainer = $TopLeft/StatsPanel/Margin/VBox/HeaderRow/TierBadge
@onready var _tier_label: Label = $TopLeft/StatsPanel/Margin/VBox/HeaderRow/TierBadge/TierLabel
@onready var _damage_label: Label = $TopLeft/StatsPanel/Margin/VBox/PlayerStats/DamageLabel
@onready var _speed_label: Label = $TopLeft/StatsPanel/Margin/VBox/PlayerStats/SpeedLabel
@onready var _pickup_label: Label = $TopLeft/StatsPanel/Margin/VBox/PlayerStats/PickupLabel
@onready var _fire_rate_label: Label = $TopLeft/StatsPanel/Margin/VBox/PlayerStats/FireRateLabel
@onready var _projectiles_label: Label = $TopLeft/StatsPanel/Margin/VBox/PlayerStats/ProjectilesLabel
@onready var _ricochet_label: Label = $TopLeft/StatsPanel/Margin/VBox/PlayerStats/RicochetLabel

var _kill_count: int = 0
var _xp_system: XpSystem = null
var _player: Node2D = null


func _ready() -> void:
	_apply_hp_frame_style()
	_apply_stats_panel_style()
	_apply_tier_badge_style()
	_set_health(100, 100)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.difficulty_tier_changed.connect(_on_difficulty_changed)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.xp_changed.connect(_on_xp_changed)
	EventBus.player_stats_changed.connect(_refresh_player_stats)


func setup(xp_system: XpSystem) -> void:
	_xp_system = xp_system
	_on_xp_changed(xp_system.current_xp, xp_system.get_xp_for_next_level(), xp_system.current_level)


func bind_player(player: Node2D) -> void:
	_player = player
	var health: HealthComponent = player.get_node("HealthComponent")
	if not health.health_changed.is_connected(_on_health_changed):
		health.health_changed.connect(_on_health_changed)
	_on_health_changed(health.current_hp, health.max_hp)
	call_deferred("_refresh_player_stats")


func _refresh_player_stats() -> void:
	if _player == null or not _player.has_method("get_hud_stats"):
		return
	var stats: Dictionary = _player.get_hud_stats()
	if _damage_label:
		_damage_label.text = "Урон снарядов: %d" % stats.get("damage", 0)
	if _speed_label:
		var speed_text := "Скорость бега: %d" % int(stats.get("move_speed", 0.0))
		var xp_bonus: float = float(stats.get("xp_gain_bonus", 0.0))
		if xp_bonus > 0.0:
			speed_text += " | +%.1f%% XP" % xp_bonus
		_speed_label.text = speed_text
	if _pickup_label:
		_pickup_label.text = "Радиус подбора: %d" % int(stats.get("pickup_range", 0.0))
	if _fire_rate_label:
		_fire_rate_label.text = "Скорострельность: %.1f/с" % stats.get("attack_speed", 0.0)
	if _projectiles_label:
		var proj_text := "Снарядов: %.1f" % float(stats.get("projectile_count", 0.0))
		if stats.get("uses_fireballs", false):
			proj_text = "Огненные шары"
		_projectiles_label.text = proj_text
	if _ricochet_label:
		var ric_pct: float = float(stats.get("ricochet_chance", 0.0))
		_ricochet_label.text = "Рикошет: %d%%" % int(roundf(ric_pct))
		_ricochet_label.visible = ric_pct > 0.0
	var mythic_name: String = stats.get("mythic_ability", "")
	if mythic_name != "" and _pickup_label:
		_pickup_label.text = "Мифик: %s" % mythic_name


func _on_health_changed(current: int, maximum: int) -> void:
	_set_health(current, maximum)


func _set_health(current: int, maximum: int) -> void:
	if _hp_fill == null:
		return
	var ratio: float = 0.0 if maximum <= 0 else float(current) / float(maximum)
	ratio = clampf(ratio, 0.0, 1.0)
	var fill_w: float = maxf(4.0, HP_BAR_WIDTH * ratio)
	_hp_fill.set_deferred("size", Vector2(fill_w, HP_BAR_HEIGHT))
	_hp_fill.visible = true
	if _hp_label:
		_hp_label.text = "%d/%d" % [current, maximum]
	if ratio > 0.55:
		_hp_fill.color = Color(0.25, 0.88, 0.38, 1.0)
	elif ratio > 0.25:
		_hp_fill.color = Color(0.95, 0.75, 0.2, 1.0)
	else:
		_hp_fill.color = Color(0.92, 0.28, 0.28, 1.0)


func _apply_hp_frame_style() -> void:
	var frame: PanelContainer = $TopLeft/BarsRow/HpBlock/HpFrame
	if frame == null:
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.16, 1.0)
	style.border_color = Color(1.0, 1.0, 1.0, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	frame.add_theme_stylebox_override("panel", style)


func _on_xp_changed(current: int, needed: int, level: int) -> void:
	if _xp_widget and _xp_widget.has_method("set_xp"):
		_xp_widget.set_xp(current, needed, level)


func _on_enemy_killed(_enemy: Node, _xp: int) -> void:
	_kill_count += 1
	if _kill_label:
		_kill_label.text = "Убийств: %d" % _kill_count


func _on_difficulty_changed(tier: int, _kills: int) -> void:
	if _tier_label == null:
		return
	if tier < 0:
		_tier_label.text = "Сложность: АД"
		return
	var labels: Array[String] = ["I", "II", "III", "IV", "V"]
	var label: String = labels[tier] if tier < labels.size() else "?"
	_tier_label.text = "Сложность: %s" % label


func _apply_tier_badge_style() -> void:
	if _tier_badge == null:
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.12, 0.28, 0.95)
	style.border_color = Color(1.0, 0.78, 0.35, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	_tier_badge.add_theme_stylebox_override("panel", style)


func _on_damage_dealt(_source: Node, target: Node, _amount: int) -> void:
	if target.is_in_group("player") and _hp_block:
		var tween := create_tween()
		tween.tween_property(_hp_block, "modulate", Color(1.0, 0.5, 0.5), 0.06)
		tween.tween_property(_hp_block, "modulate", Color.WHITE, 0.12)


func _apply_stats_panel_style() -> void:
	var panel: PanelContainer = get_node_or_null("TopLeft/StatsPanel") as PanelContainer
	if panel == null:
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.14, 0.82)
	style.border_color = Color(0.45, 0.35, 0.55, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)
