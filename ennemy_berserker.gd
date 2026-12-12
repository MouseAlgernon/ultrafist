class_name EnemyBerserker
extends EnemyBase

func _ready() -> void:
	enemy_type = EnemyType.RUNNER
	can_move = true
	can_melee = true
	can_shoot = false

	melee_cooldown = 0.6
	hp_multiplier = 0.33      # 60 * 0.33 = 20 HP
	speed_multiplier = 1.33   # 13.5 * 1.33 = 18.02
	run_anim_speed_scale = 2.0 # Ускоряем анимацию ползания в 2 раза под скорость берсерка
	damage_multiplier = 3
	custom_run_anim = "cwarling"


	body_tint = Color(0.9, 0.15, 0.1)
	glow_color = Color(1.0, 0.173, 0.051, 1.0)
	glow_energy = 1.8
	roughness_val = 0.3
	visual_scale = Vector3(0.88, 0.92, 0.88)

	super._ready()
