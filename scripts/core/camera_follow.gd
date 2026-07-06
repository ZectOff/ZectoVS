extends Camera2D
## Pixel-art camera follow with smooth cinematic zoom for black-hole sequences.

const BASE_ZOOM := Vector2.ONE
const CINEMA_ZOOM_MID := Vector2(1.34, 1.34)
const CINEMA_ZOOM_PEAK := Vector2(1.52, 1.52)

var _target: Node2D = null
var _follow_while_paused: bool = false
var _cinema_mode: bool = false
var _cinema_focus: Vector2 = Vector2.ZERO
var _zoom_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	position_smoothing_enabled = false
	limit_left = int(ArenaConfig.MARGIN)
	limit_top = int(ArenaConfig.MARGIN)
	limit_right = int(ArenaConfig.WIDTH - ArenaConfig.MARGIN)
	limit_bottom = int(ArenaConfig.HEIGHT - ArenaConfig.MARGIN)
	zoom = BASE_ZOOM
	make_current()


func bind_player(player: Node2D) -> void:
	_target = player


func set_follow_while_paused(enabled: bool) -> void:
	_follow_while_paused = enabled
	if enabled and not _cinema_mode:
		snap_to_target()


func snap_to_target() -> void:
	if _target == null or not is_instance_valid(_target):
		return
	global_position = _target.global_position.round()


func begin_cinematic_focus(world_pos: Vector2, start_zoom: Vector2 = BASE_ZOOM) -> void:
	_kill_zoom_tween()
	_cinema_mode = true
	_cinema_focus = world_pos.round()
	global_position = _cinema_focus
	zoom = start_zoom


func set_cinematic_focus(world_pos: Vector2) -> void:
	_cinema_focus = world_pos.round()
	global_position = _cinema_focus


func play_consumption_zoom(grow_duration: float, pull_duration: float, collapse_duration: float) -> Tween:
	_kill_zoom_tween()
	zoom = BASE_ZOOM
	_zoom_tween = create_tween()
	_zoom_tween.tween_property(self, "zoom", CINEMA_ZOOM_MID, grow_duration * 1.1) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_zoom_tween.tween_property(self, "zoom", CINEMA_ZOOM_PEAK, pull_duration * 0.92) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN_OUT)
	_zoom_tween.tween_property(self, "zoom", CINEMA_ZOOM_PEAK * 1.035, collapse_duration * 2.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	return _zoom_tween


func play_emergence_zoom_out(duration: float, hold_duration: float = 0.0) -> Tween:
	_kill_zoom_tween()
	zoom = CINEMA_ZOOM_PEAK
	_zoom_tween = create_tween()
	if hold_duration > 0.0:
		_zoom_tween.tween_interval(hold_duration)
	_zoom_tween.tween_property(self, "zoom", BASE_ZOOM, duration) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	return _zoom_tween


func tween_cinematic_zoom(to: Vector2, duration: float, trans: Tween.TransitionType = Tween.TRANS_CUBIC) -> Tween:
	_kill_zoom_tween()
	_zoom_tween = create_tween()
	_zoom_tween.tween_property(self, "zoom", to, duration) \
		.set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	return _zoom_tween


func end_cinematic() -> void:
	_kill_zoom_tween()
	_cinema_mode = false
	zoom = BASE_ZOOM
	snap_to_target()


func _kill_zoom_tween() -> void:
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = null


func _physics_process(_delta: float) -> void:
	if _cinema_mode:
		global_position = _cinema_focus.round()
		return
	if GameManager.is_run_paused() and not _follow_while_paused:
		return
	if _target == null or not is_instance_valid(_target):
		return
	global_position = _target.global_position.round()
