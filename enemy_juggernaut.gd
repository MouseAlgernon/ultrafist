class_name EnemyJuggernaut
extends EnemyBase

func _ready() -> void:
	enemy_type = EnemyType.BOSS 
	can_move = true
	can_melee = true
	can_shoot = false

	melee_range = 2.5
	melee_cooldown = 0.9
	hp_multiplier = 3.75      
	speed_multiplier = .9  		
	damage_multiplier = 1.8		
	custom_run_anim = "walking"
	

	body_tint = Color(0.85, 0.65, 0.2)
	glow_color = Color(1.0, 0.8, 0.2)
	glow_energy = 0.6
	metallic_val = 0.9
	roughness_val = 0.25


	super._ready()
