class_name EnemyBase
extends CharacterBody3D

enum EnemyType { RUNNER, TURRET, BOSS }
@export var enemy_type: EnemyType = EnemyType.RUNNER

@export_group("Behavior")
@export var shoot_release_delay: float = 0.45
@export var can_move: bool = true
@export var can_melee: bool = true
@export var can_shoot: bool = false
@export var melee_range: float = 1.9
@export var shoot_range: float = 18.0
@export var melee_cooldown: float = 1.0
@export var shoot_cooldown: float = 1.5
@export var bullet_scene: PackedScene = preload("res://Entitys/enemy_bullet.tscn")

# СЛОВАРЬ АНИМАЦИЙ
const ANIMS = {
	"idle": ["DRUNK IDLE ", "IDLE "],
	"walk": "sexy-walking ",
	"run": "RUNNING",
	"fall": "FALLING",
	"shoot": "FIREBALL",
	"punch_r": ["PUNCH RIGHT", "PUNCH RIGHT LOW", "PUNCH ELBOW RIGHT"],
	"punch_l": ["PUNCH LEFT"],
	"hit_light": ["HIT IN", "LOW HIT IN"],
	"hit_heavy": ["BIG HIT IN", "BIG HIT IN 2"],
	"death": ["DEATH BAKWARD", "DEATH FORWARD"]
}

# УЗЛЫ
@onready var anim: AnimationPlayer = find_child("AnimationPlayer", true, false)
@onready var model_node: Node3D = get_node_or_null("mannequin white")			# укажите точное имя узла .glb внутри Enemy
@onready var nav_agent: NavigationAgent3D = get_node_or_null("NavigationAgent3D")
@onready var wall_ray: RayCast3D = get_node_or_null("WallRay")
@export var aggro_range: float = 35.0
# СОСТОЯНИЯ
var hp: int = 50
var is_boss: bool = false
var is_dead: bool = false
var is_busy: bool = false
var next_punch_right: bool = true
var chosen_idle: String = "IDLE"
var is_blind: bool = false


var player: Node3D = null
var melee_timer: float = 0.0
var shoot_timer: float = 1.0
var path_update_timer: float = 0.0
var is_wind_launched: bool = false
var slam_damage: int = 0

func _ready() -> void:															# старт врага
	

	add_to_group("enemy")
	player = get_tree().get_first_node_in_group("player")
	is_boss = (enemy_type == EnemyType.BOSS)
	hp = Balance.runner_hp if enemy_type == EnemyType.RUNNER else Balance.turret_hp
	chosen_idle = ANIMS["idle"].pick_random()
	
	# Если узел модели называется иначе — берем первый дочерний Node3D (кроме коллизии и агента)
	if not model_node:
		for child in get_children():
			if child is Node3D and not child is CollisionShape3D and not child is RayCast3D:
				model_node = child
				break

	if anim:
		anim.animation_finished.connect(_on_attack_animation_finished)
		anim.play(chosen_idle)
	if nav_agent:
		nav_agent.path_desired_distance = 0.8
		nav_agent.target_desired_distance = melee_range - 0.3

func _physics_process(delta: float) -> void:
	if model_node:
		model_node.position.x = 0.0
		model_node.position.z = 0.0

	var on_floor = is_on_floor()
	if not on_floor:
		velocity.y -= 22.0 * delta

	# ЕСЛИ ВРАГ МЕРТВ — падает на пол под гравитацией
	if is_dead:
		if on_floor:
			velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 40.0 * delta)
		move_and_slide()
		return

		# 1. ПОЛЕТ ОТ УЛЬТЫ (ВЕТРА)
		# 1. ПОЛЕТ ОТ УЛЬТЫ (ВЕТРА) — дуга с ослабленной гравитацией
	if is_wind_launched:
		is_busy = false
		play_locomotion_anim(ANIMS["fall"])
		
		# Ослабленная гравитация в полете (10.0 вместо 22.0) + легкое сопротивление воздуха
		velocity.y -= 10.0 * delta
		velocity.x = move_toward(velocity.x, 0.0, 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 4.0 * delta)
		
		var collision := move_and_collide(velocity * delta)
		if collision:
			var normal := collision.get_normal()
			# Удар о вертикальную стену -> наносим урон от удара об стену и отскакиваем
			if abs(normal.y) < 0.5:
				is_wind_launched = false
				global_position += normal * 0.25
				velocity = normal * 3.5 + Vector3.UP * 2.0
				take_damage(slam_damage)
			# Приземление на пол -> прекращаем полет
			elif normal.y >= 0.5 and velocity.y <= 0.0:
				is_wind_launched = false
				velocity.y = 0.0
		return



	# 2. ЕСЛИ ВРАГ В ВОЗДУХЕ (прыжок или падение) — FALLING перебивает анимацию урона!
	if not on_floor:
		is_busy = false
		play_locomotion_anim(ANIMS["fall"])

	if melee_timer > 0.0:
		melee_timer -= delta
	if shoot_timer > 0.0:
		shoot_timer -= delta

	# 3. ДВИЖЕНИЕ И БОЙ
	if player and not is_blind:
		var dist = global_position.distance_to(player.global_position)
		if dist <= aggro_range:
			process_movement(delta, dist)
			process_combat(dist)
		else:
			if is_on_floor():
				velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 40.0 * delta)
			play_locomotion_anim(chosen_idle)
	elif is_blind:
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 40.0 * delta)
		play_locomotion_anim(chosen_idle)


	move_and_slide()

func process_movement(delta: float, dist: float) -> void:
	# 1. ЕСЛИ ВРАГ АТАКУЕТ, СТРЕЛЯЕТ ИЛИ ПОЛУЧАЕТ УРОН НА ПОЛУ — ОСТАНАВЛИВАЕМ ЕГО НА МЕСТЕ
	if is_busy and is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 80.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 80.0 * delta)
		look_at_player(delta)													# продолжает плавно поворачиваться лицом к игроку
		return

	if not can_move:
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, 50.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 50.0 * delta)
		look_at_player(delta)
		play_locomotion_anim(chosen_idle)
		return


	var current_speed = clamp(Balance.runner_speed, 1.0, 20.0)
	if dist > melee_range:
		var next_pos = player.global_position
		if nav_agent and NavigationServer3D.map_get_iteration_id(nav_agent.get_navigation_map()) > 0:
			path_update_timer -= delta
			if path_update_timer <= 0.0:
				nav_agent.target_position = player.global_position
				path_update_timer = 0.2
			if not nav_agent.is_navigation_finished():
				next_pos = nav_agent.get_next_path_position()

		var dir = Vector3(next_pos.x - global_position.x, 0.0, next_pos.z - global_position.z)
		if dir.length() > 0.05:
			dir = dir.normalized()
			velocity.x = move_toward(velocity.x, dir.x * current_speed, 60.0 * delta)
			velocity.z = move_toward(velocity.z, dir.z * current_speed, 60.0 * delta)
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), delta * 12.0)

		if is_on_floor():
			var hit_wall = wall_ray and wall_ray.is_colliding()
			var player_above = (player.global_position.y - global_position.y > 1.2) and dist < 5.0
			if hit_wall or player_above:
				velocity.y = 11.0
			else:
				var move_anim = ANIMS["run"] if current_speed > 7.5 else ANIMS["walk"]
				play_locomotion_anim(move_anim)
		else:
			play_locomotion_anim(ANIMS["fall"])
	else:
		velocity.x = move_toward(velocity.x, 0.0, 80.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 80.0 * delta)
		look_at_player(delta)
		if is_on_floor():
			play_locomotion_anim(chosen_idle)

func start_ranged_attack() -> void:
	if is_busy or is_dead:
		return
	is_busy = true
	if anim and anim.has_animation(ANIMS["shoot"]):
		anim.play(ANIMS["shoot"], 0.1)
	else:
		shoot_at_player()
		is_busy = false
func process_combat(dist: float) -> void:
	if can_melee and dist <= melee_range and melee_timer <= 0.0:
		perform_melee()
		melee_timer = melee_cooldown

	if can_shoot and dist <= shoot_range and shoot_timer <= 0.0:
		if has_line_of_sight():
			shoot_at_player()
			shoot_timer = shoot_cooldown
func _on_attack_animation_finished(anim_name: StringName) -> void:
	if is_dead:
		return
	if anim_name == ANIMS["shoot"]:
		shoot_at_player()
		is_busy = false


func perform_melee() -> void:													# случайный удар Право -> Лево
	if player and player.has_method("take_damage"):
		player.take_damage(Balance.runner_melee_damage)
		
	if anim:
		is_busy = true
		var pool = ANIMS["punch_r"] if next_punch_right else ANIMS["punch_l"]
		anim.play(pool.pick_random(), 0.1, 1.4)
		next_punch_right = not next_punch_right

func shoot_at_player() -> void:
	if not player or not bullet_scene:
		return

	if anim:
		is_busy = true
		anim.play(ANIMS["shoot"], 0.1, 1.3)

	# Ждём момент выброса снаряда в анимации каста
	await get_tree().create_timer(shoot_release_delay).timeout

	# Если за время замаха враг умер, улетел от ветра или потерял игрока — отменяем выстрел
	if is_dead or is_wind_launched or not is_instance_valid(player):
		return

	var bullet = bullet_scene.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position + Vector3.UP * 1.4 - global_transform.basis.z * 0.8
	bullet.shooter = self

	if enemy_type == EnemyType.BOSS:
		bullet.setup_bullet(Balance.boss_bullet_speed, Balance.boss_bullet_damage, Balance.boss_bullet_pressure, Balance.boss_head_color, Balance.boss_tail_color)
	else:
		bullet.setup_bullet(Balance.turret_bullet_speed, Balance.turret_bullet_damage, Balance.turret_bullet_pressure, Balance.turret_head_color, Balance.turret_tail_color)

	var aim_target = player.global_position + Vector3.UP * 1.55
	bullet.direction = (aim_target - bullet.global_position).normalized()



func look_at_player(delta: float) -> void:
	var angle = atan2(-(player.global_position.x - global_position.x), -(player.global_position.z - global_position.z))
	rotation.y = lerp_angle(rotation.y, angle, delta * 12.0)


func take_damage(amount: int) -> void:											# получение урона
	if is_dead:
		return
	hp -= amount
	
	if player and global_position.distance_to(player.global_position) < Balance.blood_heal_range:
		if player.has_method("heal"):
			player.heal(Balance.blood_heal_amount)
			
	if player and not is_wind_launched and can_move:
		var push_dir = Vector3(global_position.x - player.global_position.x, 0.0, global_position.z - player.global_position.z).normalized()
		velocity.x = push_dir.x * 5.0
		velocity.z = push_dir.z * 5.0

	if hp <= 0:
		die()
	elif anim and is_on_floor():												# играем анимацию урона ТОЛЬКО на полу (в воздухе приоритет у FALLING)
		is_busy = true
		var hit_pool = ANIMS["hit_heavy"] if amount >= 30 else ANIMS["hit_light"]
		anim.play(hit_pool.pick_random(), 0.05, 1.5)


	if hp <= 0:
		die()
	elif anim:
		is_busy = true
		var hit_pool = ANIMS["hit_heavy"] if amount >= 30 else ANIMS["hit_light"]
		anim.play(hit_pool.pick_random(), 0.05, 1.5)

func apply_wind_push(dir: Vector3, force: float, base_dmg: int, wall_dmg: int) -> void:
	take_damage(base_dmg)
	if hp > 0:
		is_wind_launched = true
		slam_damage = wall_dmg
		var flat_dir = Vector3(dir.x, 0.0, dir.z).normalized()
		velocity = flat_dir * force + Vector3.UP * 6.5

func die() -> void:																# быстрая смерть с падением на пол и удалением через 2 сек
	if is_dead:
		return
	is_dead = true
	
	# Переключаем слои так, чтобы труп сталкивался ТОЛЬКО с полом/стенами (слой 1), но не мешал игроку и другим врагам
	collision_layer = 0
	collision_mask = 1
	
	if anim:
		# Проигрываем смерть в 3.5 раза быстрее!
		anim.play(ANIMS["death"].pick_random(), 0.05, 3.5)
		
	await get_tree().create_timer(2.0).timeout									# труп лежит 2 секунды и исчезает
	if is_instance_valid(self):
		queue_free()

func play_locomotion_anim(anim_name: String) -> void:							# плавное переключение анимаций
	if not anim or is_busy or is_dead:
		return
	if anim.current_animation != anim_name:
		anim.play(anim_name, 0.15)

func _on_animation_finished(anim_name: StringName) -> void:						# выход из боевой анимации
	if anim_name != ANIMS["run"] and anim_name != ANIMS["walk"] and not anim_name in ANIMS["idle"]:
		is_busy = false
func set_blind_mode(blind: bool) -> void:
	is_blind = blind
	if is_blind:
		velocity.x = 0.0
		velocity.z = 0.0
		play_locomotion_anim(chosen_idle)
func has_line_of_sight() -> bool:
	var space := get_world_3d().direct_space_state
	var forward := -global_transform.basis.z.normalized()
	var from := global_position + Vector3.UP * 1.2 + forward * 0.6
	var to := player.global_position + Vector3.UP * 1.2
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.hit_from_inside = false
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	return not hit or hit.collider == player
