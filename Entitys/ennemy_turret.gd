class_name EnemyTurret
extends EnemyBase

func _ready() -> void:
	enemy_type = EnemyType.TURRET		
	can_move = false	
	can_melee = false		
	can_shoot = true
	shoot_range = 25.0
	shoot_cooldown = 1.2
	super._ready()
