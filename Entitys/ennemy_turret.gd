class_name EnemyTurret
extends EnemyBase

func _ready() -> void:
	enemy_type = EnemyType.TURRET												# берет HP из Balance.turret_hp
	can_move = false															# стоит на месте
	can_melee = false															# не бьет вблизи
	can_shoot = true
	shoot_range = 25.0
	shoot_cooldown = 1.2
	super._ready()
