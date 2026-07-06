class_name EnemyPixelBurst
extends Node2D
## Fast pixel disintegration on enemy death (Vampire Survivors style).

const DURATION := 0.36
const BOSS_DURATION := 0.44
const PIXEL_STEP := 3
const BOSS_PIXEL_STEP := 4
const MAX_PARTICLES := 88
const BOSS_MAX_PARTICLES := 160
const GRAVITY := 140.0
const DRAG := 0.90

static var _texture_images: Dictionary = {}

var _particles: Array[Dictionary] = []
var _elapsed: float = 0.0
var _duration: float = DURATION


func _ready() -> void:
	z_index = 6
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(true)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return

	for p: Dictionary in _particles:
		p["pos"] = p["pos"] + p["vel"] * delta
		p["vel"] = p["vel"] * DRAG + Vector2(0.0, GRAVITY * delta)

	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var alpha_mul: float = 1.0 - t * t

	for p: Dictionary in _particles:
		var col: Color = p["color"]
		col.a *= alpha_mul
		if col.a < 0.04:
			continue
		var sz: float = p["size"]
		var pos: Vector2 = p["pos"]
		draw_rect(Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), col)


static func spawn_from_enemy(enemy: Node2D, is_boss: bool = false) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	var tree: SceneTree = enemy.get_tree()
	if tree == null:
		return
	var vfx: Node = tree.get_first_node_in_group("vfx_container")
	if vfx == null:
		return

	var burst := EnemyPixelBurst.new()
	vfx.add_child(burst)
	burst.global_position = enemy.global_position
	burst._duration = BOSS_DURATION if is_boss else DURATION
	burst._build_from_enemy(enemy, is_boss)


func _build_from_enemy(enemy: Node2D, is_boss: bool) -> void:
	var max_count: int = BOSS_MAX_PARTICLES if is_boss else MAX_PARTICLES
	var step: int = BOSS_PIXEL_STEP if is_boss else PIXEL_STEP
	var visual: Node2D = enemy.get_node_or_null("Visual") as Node2D
	if visual == null:
		_add_fallback_burst(enemy, is_boss)
		return

	var visual_scale: float = visual.scale.x if visual.scale.x > 0.01 else 1.0
	var sprites: Array[Sprite2D] = []
	_collect_sprites(visual, sprites)

	for sprite: Sprite2D in sprites:
		if _particles.size() >= max_count:
			break
		_sample_sprite(sprite, step, visual_scale, max_count)

	if _particles.is_empty():
		_add_fallback_burst(enemy, is_boss)


func _collect_sprites(node: Node, out: Array[Sprite2D]) -> void:
	if node is Sprite2D and node.name != "Shadow":
		out.append(node)
	for child: Node in node.get_children():
		_collect_sprites(child, out)


func _sample_sprite(sprite: Sprite2D, step: int, visual_scale: float, max_count: int) -> void:
	var tex: Texture2D = sprite.texture
	if tex == null:
		return

	var img: Image = _get_cached_texture_image(tex)
	if img == null or img.is_empty():
		return

	var w: int = img.get_width()
	var h: int = img.get_height()
	if w <= 0 or h <= 0:
		return

	var pixel_size: float = clampf(step * visual_scale * 0.22, 2.0, 7.0)
	var half := Vector2(w, h) * 0.5

	for y in range(0, h, step):
		if _particles.size() >= max_count:
			return
		for x in range(0, w, step):
			if _particles.size() >= max_count:
				return
			var col: Color = img.get_pixel(x, y)
			if col.a < 0.45:
				continue

			var local := Vector2(x + 0.5, y + 0.5) - half
			var world: Vector2 = sprite.to_global(local)
			var pos: Vector2 = world - global_position

			var dir: Vector2 = pos.normalized() if pos.length_squared() > 4.0 else Vector2.from_angle(randf() * TAU)
			var speed: float = randf_range(90.0, 240.0) * visual_scale
			var vel: Vector2 = dir * speed + Vector2(randf_range(-24.0, 24.0), randf_range(-50.0, -10.0))

			_particles.append({
				"pos": pos,
				"vel": vel,
				"color": col,
				"size": pixel_size * randf_range(0.85, 1.15),
			})


static func _get_cached_texture_image(tex: Texture2D) -> Image:
	if tex == null:
		return null
	var cache_key: String = str(tex.get_rid())
	if _texture_images.has(cache_key):
		return _texture_images[cache_key]
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	_texture_images[cache_key] = img
	return img


func _add_fallback_burst(enemy: Node2D, is_boss: bool) -> void:
	var count: int = 36 if is_boss else 24
	var radius: float = 48.0 if is_boss else 28.0
	var col := Color(0.55, 0.82, 0.42)
	if enemy.has_method("get_rarity"):
		col = _color_for_tier(enemy.call("get_rarity"))

	for i in count:
		var ang: float = float(i) / float(count) * TAU + randf_range(-0.2, 0.2)
		var dist: float = randf_range(4.0, radius)
		var pos := Vector2.from_angle(ang) * dist
		_particles.append({
			"pos": pos,
			"vel": Vector2.from_angle(ang) * randf_range(80.0, 200.0) + Vector2(0.0, randf_range(-40.0, -8.0)),
			"color": col,
			"size": randf_range(2.5, 5.0),
		})


func _color_for_tier(tier: EnemyRarity.Tier) -> Color:
	match tier:
		EnemyRarity.Tier.UNCOMMON:
			return Color(0.45, 0.72, 0.95)
		EnemyRarity.Tier.RARE:
			return Color(0.72, 0.48, 0.92)
		EnemyRarity.Tier.EPIC:
			return Color(0.95, 0.82, 0.28)
		EnemyRarity.Tier.LEGENDARY:
			return Color(0.95, 0.32, 0.32)
	return Color(0.55, 0.82, 0.42)
