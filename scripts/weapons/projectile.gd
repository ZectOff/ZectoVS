extends Area2D
## Homing plasma bolt — sprite-based visuals with pooled reuse.

@export var speed: float = 400.0
@export var damage: int = 10
@export var lifetime: float = 2.2

const HIT_DISTANCE := 18.0
const HOMING_SMOOTH := 16.0

var direction: Vector2 = Vector2.RIGHT
var _source: Node = null
var _target: Node2D = null
var _assigned_target: Node2D = null
var _life_timer: float = 0.0
var _anim_time: float = 0.0
var _is_ricochet: bool = false
var _sprite: AnimatedSprite2D
var _use_procedural_fallback: bool = false
var _last_visual_frame: int = -1
var _spent: bool = false


func _ready() -> void:
	_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_use_procedural_fallback = _sprite == null or not ProjectileVisualCache.is_ready()
	if _sprite and ProjectileVisualCache.is_ready():
		_sprite.centered = true
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func setup(
	source: Node,
	dir: Vector2,
	weapon: WeaponData,
	target: Node2D = null,
	is_ricochet: bool = false
) -> void:
	_source = source
	_assigned_target = target
	_target = target
	_is_ricochet = is_ricochet
	direction = dir.normalized()
	if weapon:
		speed = weapon.projectile_speed
		damage = weapon.damage
	rotation = direction.angle()
	_life_timer = lifetime
	_anim_time = randf() * TAU
	_last_visual_frame = -1
	_spent = false
	_use_procedural_fallback = _sprite == null or not ProjectileVisualCache.is_ready()
	_apply_visual()


func _apply_visual() -> void:
	if _use_procedural_fallback:
		queue_redraw()
		return
	if _sprite == null:
		return
	var frames: SpriteFrames = ProjectileVisualCache.get_frames(_is_ricochet)
	if _sprite.sprite_frames != frames:
		_sprite.sprite_frames = frames
		_sprite.animation = "fly"
	_last_visual_frame = -1
	_sync_visual()


func _physics_process(delta: float) -> void:
	if GameManager.is_run_paused():
		return
	_life_timer -= delta
	_anim_time += delta
	if _life_timer <= 0.0:
		_release()
		return

	if _assigned_target != null:
		if not is_instance_valid(_assigned_target):
			_release()
			return
		_target = _assigned_target
	elif _target != null and not is_instance_valid(_target):
		_release()
		return

	if _assigned_target == null and _target == null:
		global_position += direction * speed * delta
		if not ArenaConfig.is_inside(global_position):
			_release()
			return
		_sync_visual()
		return

	if _target and is_instance_valid(_target):
		var to_target: Vector2 = _target.global_position - global_position
		if to_target.length() <= HIT_DISTANCE:
			_damage_enemy(_target)
			return
		var desired_angle: float = to_target.angle()
		var current_angle: float = direction.angle()
		var turn_step: float = clampf(HOMING_SMOOTH * delta, 0.0, 1.0)
		var new_angle: float = lerp_angle(current_angle, desired_angle, turn_step)
		direction = Vector2.RIGHT.rotated(new_angle)
		rotation = new_angle

	global_position += direction * speed * delta
	_sync_visual()

	if not ArenaConfig.is_inside(global_position):
		_release()


func _sync_visual() -> void:
	if _use_procedural_fallback:
		queue_redraw()
		return
	if _sprite == null:
		return
	var frame_index: int = ProjectileVisualCache.get_frame_index(_anim_time)
	if frame_index == _last_visual_frame:
		return
	_last_visual_frame = frame_index
	_sprite.frame = frame_index


func _draw() -> void:
	if not _use_procedural_fallback:
		return
	ProjectileDrawHelper.draw_bolt(self, _anim_time, _is_ricochet)


func _release() -> void:
	_assigned_target = null
	_target = null
	_source = null
	_spent = false
	set_physics_process(false)
	visible = false
	if is_in_group("pooled_projectiles"):
		if get_parent():
			get_parent().remove_child(self)
		return
	queue_free()


func return_to_pool() -> void:
	_release()


func _damage_enemy(body: Node2D) -> void:
	if _spent:
		return
	if not body.has_node("HealthComponent"):
		_release()
		return
	var health: HealthComponent = body.get_node("HealthComponent")
	if not health.is_alive():
		_release()
		return
	_spent = true
	var death_pos: Vector2 = body.global_position
	var will_kill: bool = health.current_hp <= damage
	var source: Node = _source
	health.take_damage(damage, source)
	if will_kill:
		_try_ricochet(death_pos, body, source)
	_release()


func _try_ricochet(from_pos: Vector2, killed_enemy: Node2D, source: Node) -> void:
	if _is_ricochet:
		return
	var player: Node = _resolve_ricochet_player(source)
	if player == null or not player.has_method("get_ricochet_chance"):
		return
	var chance: float = player.get_ricochet_chance()
	if chance <= 0.0 or randf() >= chance:
		return
	if not player.has_node("WeaponController"):
		return
	var weapon_ctrl: Node = player.get_node("WeaponController")
	if weapon_ctrl.has_method("spawn_ricochet_shot"):
		weapon_ctrl.spawn_ricochet_shot(from_pos, killed_enemy)


func _resolve_ricochet_player(source: Node) -> Node:
	if source != null and is_instance_valid(source):
		if source.has_method("get_ricochet_chance"):
			return source
		var parent: Node = source.get_parent()
		if parent != null and is_instance_valid(parent) and parent.has_method("get_ricochet_chance"):
			return parent
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("player")


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("enemies"):
		return
	_damage_enemy(body)


func activate_for_pool() -> void:
	visible = true
	set_physics_process(true)
	_last_visual_frame = -1
	_spent = false
	_use_procedural_fallback = _sprite == null or not ProjectileVisualCache.is_ready()
