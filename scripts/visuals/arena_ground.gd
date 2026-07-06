extends Node2D
## Grass, bushes and trees on top of the ground fill.

const GRASS_TEXTURES: Array[String] = [
	"res://assets/sprites/grass_1.png",
	"res://assets/sprites/grass_2.png",
	"res://assets/sprites/grass_3.png",
	"res://assets/sprites/grass_4.png",
]

const BUSH_TEXTURES: Array[String] = [
	"res://assets/sprites/bush_1.png",
	"res://assets/sprites/bush_2.png",
	"res://assets/sprites/bush_3.png",
]

const TREE_TEXTURES: Array[String] = [
	"res://assets/sprites/tree_1.png",
	"res://assets/sprites/tree_2.png",
	"res://assets/sprites/tree_3.png",
]

const GRASS_STEP := 44.0
const BUSH_STEP := 520.0
const TREE_STEP := 640.0

const Z_BASE := -2
const Z_INNER := -1
const Z_GRASS := 1
const Z_BUSH := 2
const Z_TREE := 3


func _ready() -> void:
	z_index = -10
	_build_base()
	_scatter_grass()
	_scatter_bushes()
	_scatter_trees()


func _build_base() -> void:
	var base := Polygon2D.new()
	base.z_index = Z_BASE
	base.color = Color(0.05, 0.1, 0.06, 1.0)
	base.polygon = PackedVector2Array([
		Vector2.ZERO,
		Vector2(ArenaConfig.WIDTH, 0.0),
		Vector2(ArenaConfig.WIDTH, ArenaConfig.HEIGHT),
		Vector2(0.0, ArenaConfig.HEIGHT),
	])
	add_child(base)

	var inner := Polygon2D.new()
	inner.z_index = Z_INNER
	inner.color = Color(0.07, 0.14, 0.08, 1.0)
	var m := ArenaConfig.MARGIN
	inner.polygon = PackedVector2Array([
		Vector2(m, m),
		Vector2(ArenaConfig.WIDTH - m, m),
		Vector2(ArenaConfig.WIDTH - m, ArenaConfig.HEIGHT - m),
		Vector2(m, ArenaConfig.HEIGHT - m),
	])
	add_child(inner)


func _scatter_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91827
	var margin := ArenaConfig.MARGIN + 20.0
	var x := margin
	while x < ArenaConfig.WIDTH - margin:
		var y := margin
		while y < ArenaConfig.HEIGHT - margin:
			if rng.randf() <= 0.85:
				_spawn_grass(
					GRASS_TEXTURES[rng.randi_range(0, GRASS_TEXTURES.size() - 1)],
					Vector2(
						x + rng.randf_range(-14.0, 14.0),
						y + rng.randf_range(-14.0, 14.0)
					),
					rng.randf_range(1.6, 2.2)
				)
			y += GRASS_STEP
		x += GRASS_STEP


func _spawn_grass(tex_path: String, pos: Vector2, scale_factor: float) -> void:
	var tex: Texture2D = load(tex_path)
	if tex == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.position = pos
	sprite.scale = Vector2.ONE * scale_factor
	sprite.rotation = 0.0
	sprite.z_index = Z_GRASS
	sprite.centered = true
	sprite.offset = Vector2(0.0, 6.0)
	add_child(sprite)


func _scatter_bushes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33112
	var margin := ArenaConfig.MARGIN + 48.0
	var x := margin
	while x < ArenaConfig.WIDTH - margin:
		var y := margin
		while y < ArenaConfig.HEIGHT - margin:
			if rng.randf() <= 0.12:
				_spawn_sprite(
					BUSH_TEXTURES[rng.randi_range(0, BUSH_TEXTURES.size() - 1)],
					Vector2(
						x + rng.randf_range(-50.0, 50.0),
						y + rng.randf_range(-50.0, 50.0)
					),
					rng.randf_range(3.5, 5.0),
					0.0,
					Z_BUSH,
					Vector2(0.0, 10.0)
				)
			y += BUSH_STEP
		x += BUSH_STEP


func _scatter_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 44561
	var margin := ArenaConfig.MARGIN + 64.0
	var x := margin
	while x < ArenaConfig.WIDTH - margin:
		var y := margin
		while y < ArenaConfig.HEIGHT - margin:
			if rng.randf() <= 0.1:
				_spawn_sprite(
					TREE_TEXTURES[rng.randi_range(0, TREE_TEXTURES.size() - 1)],
					Vector2(
						x + rng.randf_range(-80.0, 80.0),
						y + rng.randf_range(-80.0, 80.0)
					),
					rng.randf_range(4.0, 5.2),
					0.0,
					Z_TREE,
					Vector2(0.0, 24.0)
				)
			y += TREE_STEP
		x += TREE_STEP


func _spawn_sprite(
	tex_path: String,
	pos: Vector2,
	scale_factor: float,
	rotation_rad: float,
	draw_z: int,
	sprite_offset: Vector2 = Vector2.ZERO
) -> void:
	var tex: Texture2D = load(tex_path)
	if tex == null:
		push_warning("ArenaGround: missing texture %s" % tex_path)
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.position = pos
	sprite.scale = Vector2.ONE * scale_factor
	sprite.rotation = rotation_rad
	sprite.z_index = draw_z
	sprite.centered = true
	sprite.offset = sprite_offset
	add_child(sprite)
