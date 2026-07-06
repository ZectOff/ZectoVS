class_name WeaponData
extends GameResource

@export var damage: int = 10
@export var attacks_per_second: float = 1.5
@export var projectile_count: float = 1.0
@export var spread_degrees: float = 18.0
@export var projectile_speed: float = 200.0
@export var texture: Texture2D


func get_attack_interval() -> float:
	return 1.0 / maxf(attacks_per_second, 0.1)


func get_projectiles_per_second() -> float:
	return attacks_per_second * float(projectile_count)


static func create_blood_bolt() -> WeaponData:
	var weapon := WeaponData.new()
	weapon.id = "blood_bolt"
	weapon.display_name = "Blood Bolt"
	weapon.description = "A basic arcane projectile fueled by vitae."
	weapon.damage = 5
	weapon.attacks_per_second = 1.8
	weapon.projectile_count = 1.0
	weapon.spread_degrees = 22.0
	weapon.projectile_speed = 720.0
	return weapon
