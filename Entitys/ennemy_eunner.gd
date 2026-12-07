class_name EnemyRunner
extends EnemyBase

func _ready() -> void:
	enemy_type = EnemyType.RUNNER												# берет HP и скорость из Balance.runner_*
	can_move = true
	can_melee = true
	can_shoot = false															# бегун не стреляет
	super._ready()
