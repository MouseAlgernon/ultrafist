class_name EnemyBase
extends CharacterBody3D

enum EnemyType { RUNNER, TURRET, BOSS }
@export var enemy_type: EnemyType = EnemyType.RUNNER

@export_group("Behavior")
@export var can_move: bool = true
@export var can_melee: bool = true
@export var can_shoot: bool = false
@export var melee_range: float = 1.9
@export var shoot_range: float = 18.0
@export var melee_cooldown: float = 1.0
@export var shoot_cooldown: float = 1.5
@export var bullet_scene: PackedScene = preload("res://Entitys/enemy_bullet.tscn")

@onready var mesh: MeshInstance3D = get_node_or_null("MeshInstance3D")
@onready var nav_agent: NavigationAgent3D = get_node_or_null("NavigationAgent3D")
@onready var wall_ray: RayCast3D = get_node_or_null("WallRay")

var hp: int = 50
var is_boss: bool = false
var player: Node3D = null
var melee_timer: float = 0.0
var shoot_timer: float = 1.0
var path_update_timer: float = 0.0
var is_wind_launched: bool = false
var slam_damage: int = 0

func _ready() -> void:															# берем стартовые ХП из Balance
	add_to_group("enemy")
	player = get_tree().get_first_node_in_group("player")
	is_boss = (enemy_type == EnemyType.BOSS)
	hp = Balance.runner_hp if enemy_type == EnemyType.RUNNER else Balance.turret_hp
	if nav_agent:
		nav_agent.path_desired_distance = 0.8
		nav_agent.target_desired_distance = melee_range - 0.3

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 22.0 * delta

	if is_wind_launched:														# полет от ульты ветра
		move_and_slide()
		if is_on_wall():
			is_wind_launched = false
			take_damage(slam_damage)
		elif is_on_floor() and velocity.y <= 0.0:
			is_wind_launched = false
		return

	if player:
		var dist = global_position.distance_to(player.global_position)
		process_movement(delta, dist)
		process_combat(dist)

	if melee_timer > 0.0: melee_timer -= delta
	if shoot_timer > 0.0: shoot_timer -= delta
	move_and_slide()

func process_movement(delta: float, dist: float) -> void:
	if not can_move:
		look_at_player(delta)
		return

	var current_speed = Balance.runner_speed
	if dist > melee_range:
		var next_pos = player.global_position
		if nav_agent:
			path_update_timer -= delta
			if path_update_timer <= 0.0:
				nav_agent.target_position = player.global_position
				path_update_timer = 0.2
			if not nav_agent.is_navigation_finished():
				next_pos = nav_agent.get_next_path_position()

		var dir = Vector3(next_pos.x - global_position.x, 0.0, next_pos.z - global_position.z)
		if dir.length() > 0.05:
			dir = dir.normalized()
			velocity.x = lerp(velocity.x, dir.x * current_speed, 18.0 * delta)
			velocity.z = lerp(velocity.z, dir.z * current_speed, 18.0 * delta)
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), delta * 10.0)

		if is_on_floor():
			var hit_wall = wall_ray and wall_ray.is_colliding()
			var player_above = (player.global_position.y - global_position.y > 1.2) and dist < 5.0
			if hit_wall or player_above:
				velocity.y = 11.0
	else:
		velocity.x = lerp(velocity.x, 0.0, 18.0 * delta)
		velocity.z = lerp(velocity.z, 0.0, 18.0 * delta)
		look_at_player(delta)

func process_combat(dist: float) -> void:
	if can_melee and dist <= melee_range and melee_timer <= 0.0:
		if player.has_method("take_damage"):
			player.take_damage(Balance.runner_melee_damage)
		melee_timer = melee_cooldown

	if can_shoot and dist <= shoot_range and shoot_timer <= 0.0:
		shoot_at_player()
		shoot_timer = shoot_cooldown

func look_at_player(delta: float) -> void:
	var angle = atan2(-(player.global_position.x - global_position.x), -(player.global_position.z - global_position.z))
	rotation.y = lerp_angle(rotation.y, angle, delta * 12.0)

func shoot_at_player() -> void:
	if not player or not bullet_scene:
		return
	var bullet = bullet_scene.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position + Vector3.UP * 1.2 - global_transform.basis.z * 0.8
	bullet.shooter = self
	
	# Настраиваем пулю в зависимости от типа врага из Balance!
	if enemy_type == EnemyType.BOSS:
		bullet.setup_bullet(
			Balance.boss_bullet_speed,
			Balance.boss_bullet_damage,
			Balance.boss_bullet_pressure,
			Balance.boss_head_color,
			Balance.boss_tail_color
		)
	else:
		bullet.setup_bullet(
			Balance.turret_bullet_speed,
			Balance.turret_bullet_damage,
			Balance.turret_bullet_pressure,
			Balance.turret_head_color,
			Balance.turret_tail_color
		)
		
	var aim_target = player.global_position + Vector3.UP * 1.0
	bullet.direction = (aim_target - bullet.global_position).normalized()





func take_damage(amount: int) -> void:
	hp -= amount
	flash_hit()
	if player and global_position.distance_to(player.global_position) < Balance.blood_heal_range:
		if player.has_method("heal"):
			player.heal(Balance.blood_heal_amount)
	if player and not is_wind_launched and can_move:
		var push_dir = (global_position - player.global_position).normalized()
		velocity += push_dir * 8.0 + Vector3.UP * 3.0
	if hp <= 0:
		queue_free()

func apply_wind_push(dir: Vector3, force: float, base_dmg: int, wall_dmg: int) -> void:
	take_damage(base_dmg)
	if hp > 0:
		is_wind_launched = true
		slam_damage = wall_dmg
		var flat_dir = Vector3(dir.x, 0.0, dir.z).normalized()
		velocity = flat_dir * force + Vector3.UP * 6.5

func flash_hit() -> void:
	if mesh and mesh.get_active_material(0):
		var mat = mesh.get_active_material(0)
		var old_color = mat.albedo_color
		mat.albedo_color = Color.WHITE
		await get_tree().create_timer(0.08).timeout
		if is_instance_valid(self):
			mat.albedo_color = old_color
