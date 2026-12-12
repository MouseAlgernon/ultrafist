class_name EnemyJuggernaut
extends EnemyBase

func _ready() -> void:
	enemy_type = EnemyType.BOSS # Неуязвим к отбрасыванию ветром!
	can_move = true
	can_melee = true
	can_shoot = false

	melee_range = 2.5
	melee_cooldown = 0.9
	hp_multiplier = 3.75      	# Жирный танк
	speed_multiplier = .9  		# Медленно и тяжело наступает
	damage_multiplier = 1.8		# 15 * 1.8 = 27 урона
	custom_run_anim = "walking"
	
	# Тяжёлый тёмно-золотой бронированный материал
	body_tint = Color(0.85, 0.65, 0.2)
	glow_color = Color(1.0, 0.8, 0.2)
	glow_energy = 0.6
	metallic_val = 0.9
	roughness_val = 0.25


	super._ready()
