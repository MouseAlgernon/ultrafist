class_name EnemyBattlemage
extends EnemyBase

func _ready() -> void:
	enemy_type = EnemyType.RUNNER
	can_move = true
	can_melee = true
	can_shoot = true
	use_laser_sight = false # Стреляет обычными фаерболами на ходу

	shoot_range = 11.0
	shoot_cooldown = 1.5
	hp_multiplier = 1.67
	speed_multiplier = 0.96
	damage_multiplier = 2.0
	bullet_speed_multiplier = 1.1

	# Изумрудно-золотой материал
	body_tint = Color(0.1, 0.45, 0.35)
	glow_color = Color(0.2, 1.0, 0.6)
	glow_energy = 1.4
	metallic_val = 0.4
	roughness_val = 0.3
	scale = Vector3(1.08, 1.08, 1.08)

	super._ready()
