extends CharacterBody2D
## Player controller. Processes movement commands (coop-ready input layer).

@export var speed: float = 320.0
@export var pickup_range: float = 140.0

const VISION_SCREEN_FRACTION := 0.5

@onready var _health: HealthComponent = $HealthComponent
@onready var _visual: Node2D = $Visual
@onready var _collision: CollisionShape2D = $CollisionShape2D

var _move_direction := Vector2.ZERO
var _pickup_range_multiplier: float = 1.0
var _vision_radius_multiplier: float = 1.0
var _speed_bonus: float = 0.0
var _is_dead: bool = false
var player_id: int = 0


func _ready() -> void:
	add_to_group("player")
	_health.died.connect(_on_died)
	EventBus.player_spawned.emit(self)


func _physics_process(_delta: float) -> void:
	if _is_dead or GameManager.is_run_paused():
		velocity = Vector2.ZERO
		if _visual and _visual.has_method("set_moving"):
			_visual.set_moving(false)
		return
	var move_speed: float = speed + _speed_bonus
	var is_moving := _move_direction != Vector2.ZERO
	if is_moving:
		velocity = _move_direction.normalized() * move_speed
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	global_position = global_position.round()
	_clamp_to_arena()
	if _visual and _visual.has_method("set_facing") and is_moving:
		_visual.set_facing(_move_direction)
	if _visual and _visual.has_method("set_moving"):
		_visual.set_moving(is_moving)


func get_half_size() -> Vector2:
	if _collision and _collision.shape is RectangleShape2D:
		return _collision.shape.size * 0.5 * scale
	return Vector2(32.0, 32.0)


func _clamp_to_arena() -> void:
	global_position = ArenaConfig.clamp_position(global_position, get_half_size())


func apply_command(command: GameCommand) -> void:
	match command.type:
		GameCommand.Type.MOVE:
			_move_direction = command.data.get("direction", Vector2.ZERO)


func set_move_direction(direction: Vector2) -> void:
	_move_direction = direction


func get_health_component() -> HealthComponent:
	return _health


func get_pickup_range() -> float:
	return pickup_range * _pickup_range_multiplier


func get_base_vision_radius() -> float:
	var viewport: Viewport = get_viewport()
	if viewport:
		var size: Vector2 = viewport.get_visible_rect().size
		return minf(size.x, size.y) * VISION_SCREEN_FRACTION
	return 360.0


func get_vision_radius() -> float:
	return get_base_vision_radius() * _vision_radius_multiplier


func multiply_vision_radius(multiplier: float) -> void:
	_vision_radius_multiplier *= multiplier
	EventBus.player_stats_changed.emit()


func is_position_in_vision(world_position: Vector2) -> bool:
	var radius: float = get_vision_radius()
	return global_position.distance_squared_to(world_position) <= radius * radius


func is_enemy_in_vision(enemy: Node2D) -> bool:
	if enemy == null or not is_instance_valid(enemy):
		return false
	return is_position_in_vision(enemy.global_position)


func get_move_speed() -> float:
	return speed + _speed_bonus


var _mythic_ability: String = ""
var _xp_gain_bonus: float = 0.0
var _ricochet_chance: float = 0.0
var _xp_boost_last_claimed_decade: int = -1
var _xp_boost_offered_decade: int = -1


func has_mythic_ability() -> bool:
	return _mythic_ability != ""


func get_mythic_ability() -> String:
	return _mythic_ability


func set_mythic_ability(ability_id: String) -> void:
	_mythic_ability = ability_id
	EventBus.player_stats_changed.emit()


func get_hud_stats() -> Dictionary:
	var stats := {
		"move_speed": get_move_speed(),
		"pickup_range": get_pickup_range(),
		"vision_radius": get_vision_radius(),
		"damage": 0,
		"attack_speed": 0.0,
		"projectile_count": 0,
		"xp_gain_bonus": _xp_gain_bonus * 100.0,
		"ricochet_chance": _ricochet_chance * 100.0,
		"mythic_ability": UpgradeSystem.get_mythic_display_name(_mythic_ability),
	}
	if has_node("WeaponController"):
		var weapon_ctrl: Node = get_node("WeaponController")
		if weapon_ctrl.has_method("get_display_stats"):
			var weapon_stats: Dictionary = weapon_ctrl.get_display_stats()
			for key: String in weapon_stats:
				stats[key] = weapon_stats[key]
	return stats


func add_move_speed_bonus(amount: float) -> void:
	_speed_bonus += amount
	EventBus.player_stats_changed.emit()


func add_move_speed(amount: float) -> void:
	add_move_speed_bonus(amount * 25.0)


func multiply_pickup_range(multiplier: float) -> void:
	_pickup_range_multiplier *= multiplier


func get_level_decade(level: int) -> int:
	return level / 10


func can_offer_xp_boost(level: int) -> bool:
	var decade: int = get_level_decade(level)
	if _xp_boost_last_claimed_decade >= decade:
		return false
	if _xp_boost_offered_decade == decade:
		return false
	return true


func mark_xp_boost_offered(level: int) -> void:
	_xp_boost_offered_decade = get_level_decade(level)


func add_xp_gain_bonus(percent_fraction: float, level: int) -> void:
	_xp_gain_bonus += percent_fraction
	_xp_boost_last_claimed_decade = get_level_decade(level)
	EventBus.player_stats_changed.emit()


func get_xp_gain_bonus_multiplier() -> float:
	return _xp_gain_bonus


func get_ricochet_chance() -> float:
	return _ricochet_chance


func is_ricochet_maxed() -> bool:
	return _ricochet_chance >= 1.0


func add_ricochet_chance(percent: float) -> void:
	_ricochet_chance = minf(1.0, _ricochet_chance + percent / 100.0)
	EventBus.player_stats_changed.emit()


func export_run_state() -> Dictionary:
	var state := {
		"ricochet_chance": _ricochet_chance,
		"speed_bonus": _speed_bonus,
		"pickup_range_multiplier": _pickup_range_multiplier,
		"vision_radius_multiplier": _vision_radius_multiplier,
		"mythic_ability": _mythic_ability,
		"xp_gain_bonus": _xp_gain_bonus,
		"max_hp": _health.max_hp,
	}
	if has_node("WeaponController"):
		var weapon_ctrl: Node = get_node("WeaponController")
		if weapon_ctrl.has_method("export_run_state"):
			state["weapon"] = weapon_ctrl.export_run_state()
	return state


func import_run_state(state: Dictionary) -> void:
	_ricochet_chance = float(state.get("ricochet_chance", 0.0))
	_speed_bonus = float(state.get("speed_bonus", 0.0))
	_pickup_range_multiplier = float(state.get("pickup_range_multiplier", 1.0))
	_vision_radius_multiplier = float(state.get("vision_radius_multiplier", 1.0))
	_xp_gain_bonus = float(state.get("xp_gain_bonus", 0.0))
	var mythic_id: String = str(state.get("mythic_ability", ""))
	if has_node("WeaponController") and state.has("weapon"):
		get_node("WeaponController").import_run_state(state["weapon"])
	if state.has("max_hp"):
		_health.max_hp = int(state["max_hp"])
		_health.heal(_health.max_hp)
	if mythic_id != "" and not has_mythic_ability():
		UpgradeSystem.apply_mythic(self, mythic_id)
	elif mythic_id != "":
		_mythic_ability = mythic_id
	EventBus.player_stats_changed.emit()


func prepare_black_hole_emergence() -> void:
	_move_direction = Vector2.ZERO
	velocity = Vector2.ZERO
	set_physics_process(false)
	if has_node("WeaponController"):
		get_node("WeaponController").set_process(false)


func finish_black_hole_emergence() -> void:
	_is_dead = false
	set_physics_process(true)
	if has_node("WeaponController"):
		get_node("WeaponController").set_process(true)


func is_dead() -> bool:
	return _is_dead


func begin_death() -> void:
	_move_direction = Vector2.ZERO
	velocity = Vector2.ZERO
	set_collision_layer_value(2, false)
	set_collision_mask_value(3, false)
	if has_node("WeaponController"):
		get_node("WeaponController").set_process(false)
	if _visual and _visual.has_method("play_death"):
		await _visual.play_death()
	else:
		await get_tree().create_timer(1.2).timeout


func _on_died() -> void:
	if _is_dead:
		return
	_is_dead = true
	_move_direction = Vector2.ZERO
	velocity = Vector2.ZERO
	EventBus.player_died.emit(self)
