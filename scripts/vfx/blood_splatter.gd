class_name BloodSplatter
extends Node2D
## Blood pool left behind when an enemy dies. Random shape, fades over 2 seconds.

const FADE_DURATION := 2.0
const BOSS_FADE_DURATION := 4.5
const BOSS_POOL_COUNT := 6

const BLOOD_TEXTURES: Array[String] = [
	"res://assets/sprites/blood_pool_round.png",
	"res://assets/sprites/blood_pool_blob.png",
	"res://assets/sprites/blood_pool_smear.png",
	"res://assets/sprites/blood_pool_drip.png",
]

const MAX_ACTIVE_POOLS := 36
static var _active_pools: Array[Node2D] = []


func _ready() -> void:
	z_index = 2
	set_random_texture()
	if has_meta("pool_rotation"):
		rotation = float(get_meta("pool_rotation"))
	else:
		rotation = randf_range(0.0, TAU)
	if has_meta("pool_scale"):
		scale = Vector2.ONE * float(get_meta("pool_scale"))
	else:
		scale = Vector2.ONE * randf_range(0.9, 1.35)
	var fade_time: float = FADE_DURATION
	if has_meta("fade_duration"):
		fade_time = get_meta("fade_duration")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, fade_time)
	tween.finished.connect(queue_free)


static func spawn_at(world_pos: Vector2, from_node: Node) -> void:
	_spawn_single(world_pos, from_node, 1.0, FADE_DURATION)


static func spawn_boss_pools_at(world_pos: Vector2, from_node: Node) -> void:
	for i in BOSS_POOL_COUNT:
		var offset := Vector2(
			randf_range(-72.0, 72.0),
			randf_range(-56.0, 56.0)
		)
		var pool_scale := randf_range(2.4, 3.6)
		_spawn_single(world_pos + offset, from_node, pool_scale, BOSS_FADE_DURATION)


static func _spawn_single(
	world_pos: Vector2,
	from_node: Node,
	pool_scale: float,
	fade_time: float
) -> void:
	while _active_pools.size() >= MAX_ACTIVE_POOLS:
		var oldest: Node2D = _active_pools.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()
	var vfx: Node = from_node.get_tree().get_first_node_in_group("vfx_container")
	if vfx == null:
		return
	var scene: PackedScene = preload("res://scenes/vfx/blood_splatter.tscn")
	var splatter: Node2D = scene.instantiate()
	splatter.set_meta("fade_duration", fade_time)
	splatter.set_meta("pool_scale", pool_scale)
	splatter.set_meta("pool_rotation", randf_range(0.0, TAU))
	splatter.scale = Vector2.ONE * pool_scale
	vfx.add_child(splatter)
	splatter.global_position = world_pos
	_active_pools.append(splatter)
	splatter.tree_exiting.connect(func() -> void:
		_active_pools.erase(splatter)
	)


func set_random_texture() -> void:
	var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
	if sprite == null:
		return
	var tex_path: String = BLOOD_TEXTURES.pick_random()
	var tex: Texture2D = load(tex_path)
	if tex:
		sprite.texture = tex
