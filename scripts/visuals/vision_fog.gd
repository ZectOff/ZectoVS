extends CanvasLayer
## Semi-transparent fog outside the player's vision circle (follows player on screen).

@onready var _fog_rect: ColorRect = $FogRect

var _player: Node2D = null
var _shader_mat: ShaderMaterial = null


func _ready() -> void:
	layer = 3
	_shader_mat = _fog_rect.material as ShaderMaterial
	_fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind_player(player: Node2D) -> void:
	_player = player


func _process(_delta: float) -> void:
	if _shader_mat == null or _player == null or not is_instance_valid(_player):
		return
	if not _player.has_method("get_vision_radius"):
		return

	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var center_px: Vector2 = _get_player_screen_position(viewport_size)

	_shader_mat.set_shader_parameter("viewport_size", viewport_size)
	_shader_mat.set_shader_parameter("center_px", center_px)
	_shader_mat.set_shader_parameter("radius_px", _player.get_vision_radius())


func _get_player_screen_position(viewport_size: Vector2) -> Vector2:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera:
		return camera.get_canvas_transform() * _player.global_position
	return viewport_size * 0.5
