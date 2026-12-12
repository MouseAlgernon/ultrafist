class_name EnemyOfficer
extends EnemyBase

func _ready() -> void:
	enemy_type = EnemyType.RUNNER
	can_move = true
	can_melee = true
	can_shoot = true
	use_laser_sight = false # Стреляет обычными фаерболами на ходу

	shoot_range = 16.0
	shoot_cooldown = 3.0
	hp_multiplier = 1.4
	speed_multiplier = 0.9
	bullet_speed_multiplier = 0.8

	# Изумрудно-золотой материал
	body_tint = Color(0.1, 0.45, 0.35)
	glow_color = Color(0.0, 0.225, 0.245, 1.0)
	glow_energy = 1.4
	metallic_val = 0.4
	roughness_val = 0.3
	scale = Vector3(1.08, 1.08, 1.08)

	super._ready()
