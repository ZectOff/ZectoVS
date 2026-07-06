extends Node2D
## Heroine sprite — idle bob + directional walk cycles.

signal death_animation_finished

@export var bob_amount: float = 1.5
@export var bob_speed: float = 4.0
@export var walk_frame_time: float = 0.11

const IDLE_TEXTURE := "res://assets/sprites/heroine/heroine_idle.png"
const WALK_RIGHT_TEXTURES: Array[String] = [
	"res://assets/sprites/heroine/heroine_walk_right_0.png",
	"res://assets/sprites/heroine/heroine_walk_right_1.png",
	"res://assets/sprites/heroine/heroine_walk_right_2.png",
	"res://assets/sprites/heroine/heroine_walk_right_3.png",
]
const WALK_LEFT_TEXTURES: Array[String] = [
	"res://assets/sprites/heroine/heroine_walk_left_0.png",
	"res://assets/sprites/heroine/heroine_walk_left_1.png",
	"res://assets/sprites/heroine/heroine_walk_left_2.png",
	"res://assets/sprites/heroine/heroine_walk_left_3.png",
]

@onready var _shadow: Sprite2D = $Shadow
@onready var _body: Sprite2D = $Body

var _time: float = 0.0
var _walk_timer: float = 0.0
var _walk_frame: int = 0
var _is_moving: bool = false
var _death_playing: bool = false
var _facing_right: bool = true
var _walk_right: Array[Texture2D] = []
var _walk_left: Array[Texture2D] = []
var _idle_texture: Texture2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale.x = absf(scale.x)
	if _shadow:
		_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_shadow.z_index = -2
	_idle_texture = load(IDLE_TEXTURE)
	for path: String in WALK_RIGHT_TEXTURES:
		var tex: Texture2D = load(path)
		if tex:
			_walk_right.append(tex)
	for path: String in WALK_LEFT_TEXTURES:
		var tex: Texture2D = load(path)
		if tex:
			_walk_left.append(tex)
	if _idle_texture:
		_body.texture = _idle_texture


func _process(delta: float) -> void:
	if _death_playing:
		return

	if _is_moving:
		_animate_walk(delta)
		position.y = move_toward(position.y, 0.0, 14.0 * delta)
	else:
		_set_idle_frame()
		_time += delta
		position.y = sin(_time * bob_speed) * bob_amount


func set_moving(moving: bool) -> void:
	_is_moving = moving
	if not moving:
		_walk_timer = 0.0
		_walk_frame = 0


func set_facing(direction: Vector2) -> void:
	if _death_playing:
		return
	var new_facing := _facing_right
	if direction.x < -0.1:
		new_facing = false
	elif direction.x > 0.1:
		new_facing = true
	if new_facing != _facing_right:
		_facing_right = new_facing
		_walk_frame = 0
		_walk_timer = 0.0
		if _is_moving:
			_set_walk_frame(0)
	scale.x = absf(scale.x)


func play_shoot(_world_angle: float, _shots: int = 1) -> void:
	pass


func play_death() -> void:
	if _death_playing:
		return
	_death_playing = true
	set_process(false)
	position.y = 0.0

	var player := get_parent() as Node2D
	var wound := create_tween()
	modulate = Color(1.6, 0.35, 0.35, 1.0)
	wound.tween_property(self, "modulate", Color(1.0, 0.55, 0.55, 1.0), 0.28).set_trans(Tween.TRANS_SINE)
	await wound.finished

	var fall_dir: float = 1.0 if _facing_right else -1.0
	var fall := create_tween().set_parallel(true)
	fall.tween_property(self, "rotation", PI * 0.5 * fall_dir, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	fall.tween_property(self, "position:y", 20.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall.finished

	if player != null:
		_spawn_death_blood(player.global_position, player)

	await get_tree().create_timer(0.85).timeout
	modulate = Color(0.75, 0.75, 0.8, 0.85)
	death_animation_finished.emit()


func _animate_walk(delta: float) -> void:
	_walk_timer += delta
	if _walk_timer >= walk_frame_time:
		_walk_timer = 0.0
		var frames := _active_walk_frames()
		_walk_frame = (_walk_frame + 1) % maxi(1, frames.size())
		_set_walk_frame(_walk_frame)


func _active_walk_frames() -> Array[Texture2D]:
	return _walk_right if _facing_right else _walk_left


func _set_idle_frame() -> void:
	if _idle_texture:
		_body.texture = _idle_texture


func _set_walk_frame(frame: int) -> void:
	var frames := _active_walk_frames()
	if frames.is_empty():
		return
	_body.texture = frames[clampi(frame, 0, frames.size() - 1)]


func _spawn_death_blood(world_pos: Vector2, from_node: Node) -> void:
	BloodSplatter.spawn_at(world_pos, from_node)
	for i in 3:
		await get_tree().create_timer(0.18).timeout
		var offset := Vector2(randf_range(-28.0, 28.0), randf_range(-12.0, 18.0))
		BloodSplatter.spawn_at(world_pos + offset, from_node)
