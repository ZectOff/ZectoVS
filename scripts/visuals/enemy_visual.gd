extends Node2D
## Layered enemy visuals with rarity-specific body sprites and scale.

@export var bob_amount: float = 1.5
@export var bob_speed: float = 3.0

const BASE_SCALE := 1.6

@onready var _body: Sprite2D = $Body
@onready var _eyes: Sprite2D = $Eyes
@onready var _shadow: Sprite2D = $Shadow

var _time: float = 0.0
var _tier: EnemyRarity.Tier = EnemyRarity.Tier.COMMON
var _lod_light: bool = false


func _process(delta: float) -> void:
	if GameManager.is_run_paused():
		return
	if _lod_light:
		return
	_time += delta
	position.y = sin(_time * bob_speed) * bob_amount


func set_lod_light(enabled: bool) -> void:
	if _lod_light == enabled:
		return
	_lod_light = enabled
	if _lod_light:
		position.y = 0.0
		if _shadow:
			_shadow.visible = false
	elif _shadow:
		_shadow.visible = true


func apply_rarity(tier: EnemyRarity.Tier) -> void:
	_tier = tier
	if _body == null:
		_body = get_node_or_null("Body") as Sprite2D
	if _eyes == null:
		_eyes = get_node_or_null("Eyes") as Sprite2D
	if _shadow == null:
		_shadow = get_node_or_null("Shadow") as Sprite2D
	var tex_path: String = EnemyRarity.get_body_texture_path(tier)
	var tex: Texture2D = load(tex_path)
	if tex and _body:
		_body.texture = tex

	var rarity_scale: float = EnemyRarity.get_visual_scale(tier)
	scale = Vector2(BASE_SCALE, BASE_SCALE) * rarity_scale

	if _eyes:
		_eyes.modulate = _eye_color_for_tier(tier)
		_eyes.modulate.a = 0.92
	if _shadow:
		_shadow.scale = Vector2(1.0 + (rarity_scale - 1.0) * 0.6, 1.0)


func _eye_color_for_tier(tier: EnemyRarity.Tier) -> Color:
	match tier:
		EnemyRarity.Tier.COMMON:
			return Color(1.0, 0.95, 0.7)
		EnemyRarity.Tier.UNCOMMON:
			return Color(0.7, 0.9, 1.0)
		EnemyRarity.Tier.RARE:
			return Color(0.85, 0.6, 1.0)
		EnemyRarity.Tier.EPIC:
			return Color(1.0, 0.92, 0.35)
		EnemyRarity.Tier.LEGENDARY:
			return Color(1.0, 0.35, 0.35)
	return Color.WHITE
