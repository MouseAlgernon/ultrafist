extends CharacterBody3D

# НАСТРОЙКИ ВРАГА
var speed = 6.5
var acceleration = 18.0
var jump_force = 11.0
var hp = 75
var damage = 15
var attack_range = 1.9
var shoot_range = 14.0
var attack_cooldown = 1.0
var shoot_cooldown = 1.8

const BULLET_SCENE = preload("res://Entitys/enemy_bullet.tscn")							# путь к сцене снаряда

# УЗЛЫ
@onready var mesh: MeshInstance3D = get_node_or_null("MeshInstance3D")
@onready var nav_agent: NavigationAgent3D = get_node_or_null("NavigationAgent3D")
@onready var wall_ray: RayCast3D = get_node_or_null("WallRay")

# СОСТОЯНИЯ
var player: Node3D = null
var attack_timer = 0.0
var shoot_timer = 1.0
var path_update_timer = 0.0
var is_wind_launched = false
var slam_damage = 0

func _ready() -> void:															# поиск игрока
	add_to_group("enemy")
	player = get_tree().get_first_node_in_group("player")
	if not player:
		print("ВНИМАНИЕ: Игрок не добавлен в группу 'player'!")
	if nav_agent:
		nav_agent.path_desired_distance = 0.8
		nav_agent.target_desired_distance = attack_range - 0.3

func _physics_process(delta: float) -> void:
	# ГРАВИТАЦИЯ
	if not is_on_floor():
		velocity.y -= 22.0 * delta

	# 1. ПОЛЕТ ОТ УЛЬТЫ (ВЕТРА)
	if is_wind_launched:
		move_and_slide()
		if is_on_wall():														# удар об стену до падения
			is_wind_launched = false
			take_damage(slam_damage)
		elif is_on_floor() and velocity.y <= 0.0:								# упал на пол
			is_wind_launched = false
		return

	# 2. ДВИЖЕНИЕ И АТАКА
	if player:
		var dist_to_player = global_position.distance_to(player.global_position)

		if dist_to_player > attack_range:										# бежит к игроку
			var next_pos = player.global_position
			
			# Используем навигацию, только если путь реально построен
			if nav_agent:
				path_update_timer -= delta
				if path_update_timer <= 0.0:
					nav_agent.target_position = player.global_position
					path_update_timer = 0.2
				if not nav_agent.is_navigation_finished():
					next_pos = nav_agent.get_next_path_position()

			var dir = (next_pos - global_position)
			dir.y = 0.0
			if dir.length() > 0.05:
				dir = dir.normalized()
				velocity.x = lerp(velocity.x, dir.x * speed, acceleration * delta)
				velocity.z = lerp(velocity.z, dir.z * speed, acceleration * delta)
				rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), delta * 10.0)

			# Прыжок через препятствия
			if is_on_floor():
				var hit_wall = wall_ray and wall_ray.is_colliding()
				var player_above = (player.global_position.y - global_position.y > 1.2) and dist_to_player < 5.0
				if hit_wall or player_above:
					velocity.y = jump_force

			# Стрельба на средней дистанции
			if dist_to_player <= shoot_range and shoot_timer <= 0.0:
				shoot_at_player()
				shoot_timer = shoot_cooldown
		else:																	# бьет вблизи, если подошел вплотную
			velocity.x = lerp(velocity.x, 0.0, acceleration * delta)
			velocity.z = lerp(velocity.z, 0.0, acceleration * delta)
			var target_angle = atan2(-(player.global_position.x - global_position.x), -(player.global_position.z - global_position.z))
			rotation.y = lerp_angle(rotation.y, target_angle, delta * 12.0)
			
			if attack_timer <= 0.0:
				if player.has_method("take_damage"):
					player.take_damage(damage)
				attack_timer = attack_cooldown

	if attack_timer > 0.0:
		attack_timer -= delta
	if shoot_timer > 0.0:
		shoot_timer -= delta

	move_and_slide()

func shoot_at_player() -> void:													# выстрел снарядом
	if not player:
		return
	var bullet = BULLET_SCENE.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position + Vector3.UP * 1.2
	var aim_target = player.global_position + Vector3.UP * 1.0
	bullet.direction = (aim_target - bullet.global_position).normalized()

func take_damage(amount: int) -> void:											# получение урона
	hp -= amount
	flash_hit()
	
	# Лечение кровью в упор (как в ULTRAKILL)
	if player and global_position.distance_to(player.global_position) < 4.5:
		if player.has_method("heal"):
			player.heal(10)
			
	if player and not is_wind_launched:
		var push_dir = (global_position - player.global_position).normalized()
		velocity += push_dir * 8.0 + Vector3.UP * 3.0

	if hp <= 0:
		die()

func apply_wind_push(dir: Vector3, force: float, base_dmg: int, wall_dmg: int) -> void:
	take_damage(base_dmg)
	if hp > 0:
		is_wind_launched = true
		slam_damage = wall_dmg
		var flat_dir = Vector3(dir.x, 0.0, dir.z).normalized()
		velocity = flat_dir * force + Vector3.UP * 6.5

func flash_hit() -> void:														# белая вспышка при попадании
	if mesh and mesh.get_active_material(0):
		var mat = mesh.get_active_material(0)
		var old_color = mat.albedo_color
		mat.albedo_color = Color.WHITE
		await get_tree().create_timer(0.08).timeout
		if is_instance_valid(self):
			mat.albedo_color = old_color

func die() -> void:																# смерть
	if player and player.has_method("add_overdrive"):
		player.add_overdrive(15.0)
	queue_free()
