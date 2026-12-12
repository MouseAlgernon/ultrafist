class_name EnemySniper
extends EnemyBase

func _ready() -> void:
	enemy_type = EnemyType.TURRET
	can_move = false
	can_melee = false
	can_shoot = true
	use_laser_sight = true # Включает 2-секундный луч наведения перед выстрелом!

	shoot_range = 45.0
	aggro_range = 50.0
	shoot_cooldown = 3.0
	hp_multiplier = 0.01
	bullet_speed_multiplier = 2.4 # Очень быстрая снайперская пуля
	damage_multiplier = 2.6

	# Фиолетовый неоновый материал
	body_tint = Color(0.25, 0.1, 0.45)
	glow_color = Color(0.75, 0.2, 1.0)
	glow_energy = 2.2
	metallic_val = 0.6
	roughness_val = 0.25

	super._ready()
