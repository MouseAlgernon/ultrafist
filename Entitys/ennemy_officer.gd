class_name EnemyBattlemage
extends EnemyBase

@export_group("ИИ Дистанции Мага")
@export var retreat_distance: float = 8.5    
@export var preferred_min_dist: float = 10.0 
@export var preferred_max_dist: float = 16.0  
@export var strafe_speed_mult: float = 0.75  

var _strafe_dir: float = 1.0
var _strafe_timer: float = 0.0
var base_spd: float = 8.5 * speed_multiplier


func _ready() -> void:
	enemy_type = EnemyType.TURRET
	can_move = true
	can_melee = true
	can_shoot = true

	shoot_cooldown = 1.5
	hp_multiplier = 1.67
	damage_multiplier = 2.0

	
	body_tint = Color(0.148, 0.223, 0.0, 1.0)
	glow_color =Color(0.342, 0.499, 0.0, 1.0)
	glow_energy = 2.2
	roughness_val = 0.25
	visual_scale = Vector3(1.05, 1.15, 1.05)

	super._ready()
	_strafe_dir = 1.0 if randf() > 0.5 else -1.0


func _physics_process(delta: float) -> void:

	super._physics_process(delta)
	if is_dead:
		return

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if not is_instance_valid(player):
		return

	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	if dist < 0.01:
		return

	var dir_to_player := to_player / dist
	var right_dir := Vector3(-dir_to_player.z, 0.0, dir_to_player.x)
	var base_spd: float = Balance.runner_speed * speed_multiplier

	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = randf_range(2.5, 3.5)
		_strafe_dir = -_strafe_dir

	var wish_vel := Vector3.ZERO

	if dist < retreat_distance:
		wish_vel = (-dir_to_player + right_dir * _strafe_dir * 0.35).normalized() * base_spd
		if is_on_wall():
			_strafe_dir = -_strafe_dir
			wish_vel = right_dir * _strafe_dir * base_spd
	elif dist > preferred_max_dist:

		wish_vel = dir_to_player * base_spd
	else:
		wish_vel = right_dir * _strafe_dir * (base_spd * strafe_speed_mult)

	velocity.x = wish_vel.x
	velocity.z = wish_vel.z


	var target_yaw := atan2(-dir_to_player.x, -dir_to_player.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, 10.0 * delta)
