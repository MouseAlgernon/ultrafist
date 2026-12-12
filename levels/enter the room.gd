extends Area3D

@export var door_body: StaticBody3D
@export var closed_offset: Vector3 = Vector3(0, -3.5, 0) # Куда сдвинется дверь при закрытии (например, вниз)
@export var close_speed: float = 0.25 # Время захлопывания в секундах

var is_triggered: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# На старте уровня усыпляем всех врагов, чтобы они не видели игрока сквозь проём
	get_tree().call_group("enemy", "set_blind_mode", true)

func _on_body_entered(body: Node3D) -> void:
	if is_triggered or not body.is_in_group("player"):
		return
	
	is_triggered = true
	set_deferred("monitoring", false) # Отключаем триггер навсегда
	
	# 1. Намертво захлопываем дверь
	if door_body:
		var col = door_body.find_child("CollisionShape3D", true, false)
		if col:
			col.set_deferred("disabled", false)
			
		var tween := create_tween()
		tween.tween_property(door_body, "position", door_body.position + closed_offset, close_speed).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	
	# 2. Будим всех врагов на уровне
	get_tree().call_group("enemy", "set_blind_mode", false)
