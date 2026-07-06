extends Node
## Pre-bakes plasma bolt animation frames so live projectiles use cheap sprites.

const FRAME_COUNT := 16
const FRAME_DURATION := 1.0 / 24.0
const VIEWPORT_SIZE := Vector2i(96, 48)
const BAKE_ORIGIN := Vector2(40.0, 24.0)

var _frames_normal: SpriteFrames
var _frames_ricochet: SpriteFrames
var _ready_frames: bool = false


func _ready() -> void:
	call_deferred("_build_frames")


func is_ready() -> bool:
	return _ready_frames


func get_frames(is_ricochet: bool) -> SpriteFrames:
	return _frames_ricochet if is_ricochet else _frames_normal


func get_frame_index(anim_time: float) -> int:
	return int(floor(anim_time / FRAME_DURATION)) % FRAME_COUNT


func _build_frames() -> void:
	var viewport := SubViewport.new()
	viewport.size = VIEWPORT_SIZE
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)

	var drawer := ProjectileBakeCanvas.new()
	drawer.position = BAKE_ORIGIN
	viewport.add_child(drawer)

	_frames_normal = SpriteFrames.new()
	_frames_ricochet = SpriteFrames.new()
	_frames_normal.add_animation("fly")
	_frames_ricochet.add_animation("fly")
	_frames_normal.set_animation_speed("fly", 24.0)
	_frames_ricochet.set_animation_speed("fly", 24.0)
	_frames_normal.set_animation_loop("fly", true)
	_frames_ricochet.set_animation_loop("fly", true)

	for ricochet: bool in [false, true]:
		var frames: SpriteFrames = _frames_ricochet if ricochet else _frames_normal
		drawer.is_ricochet = ricochet
		for i in FRAME_COUNT:
			drawer.anim_time = float(i) * FRAME_DURATION
			drawer.queue_redraw()
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var image: Image = viewport.get_texture().get_image()
			if image == null or image.is_empty():
				continue
			var texture := ImageTexture.create_from_image(image)
			frames.add_frame("fly", texture, FRAME_DURATION)

	viewport.queue_free()
	_ready_frames = true
