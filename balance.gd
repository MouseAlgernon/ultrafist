extends Node

# --- УПРАВЛЕНИЕ И НАСТРОЙКИ ---
var mouse_sensitivity: float = 0.4
var master_volume: float = 1.0

var coyote_time: float = 0.15

# --- НАСТРОЙКИ ГРАФИКИ ---

var graphics_high: bool = not OS.has_feature("web")	
func apply_graphics_settings() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if not tree:
		return

	for node in tree.root.find_children("*", "WorldEnvironment", true, false):
		var world_env := node as WorldEnvironment
		if world_env and world_env.environment:
			world_env.environment.glow_enabled = graphics_high
			world_env.environment.ssao_enabled = graphics_high
			world_env.environment.ssr_enabled = graphics_high


	# 3. Уведомляем NPC и другие объекты о смене графики
	tree.call_group("graphics_sensitive", "on_graphics_changed", graphics_high)


# --- КАМЕРА: НАКЛОН И ПОКАЧИВАНИЕ ---
var cam_tilt_angle: float = 2.2													# легкий наклон камеры вправо/влево (градусы)
var cam_tilt_speed: float = 10.0												# плавность наклона
var cam_bob_freq: float = 11.0													# частота шагов
var cam_bob_amp: float = 0.045													# амплитуда легкого покачивания вверх-вниз


# --- РЕЖИМЫ УЛЬТЫ ---
var ult_mode: int = 0															# 0 = боевой ветер (сбивает врагов), 1 = взлет игрока ввысь
var ult_jump_up_force: float = 15.0												# сила вертикального взлета игрока вверх
var ult_jump_forward_force: float = 8.0											# легкий толчок вперед по взгляду
var ult_jump_enemy_nudge: float = 2.5											# еле заметный толчок врагов (без полета)
									# толчок от камеры (позволяет лететь вперед, глядя вниз-назад)

var slide_dash_speed: float = 28.0												# начальная скорость мега-дэша в подкате
var slide_friction: float = 45.0												# скорость замедления подката
var slam_min_height: float = 3.4												# высота (~2 головы), выше которой срабатывает слэм
var slam_dive_speed: float = 38.0												# скорость пикирования вниз
var slam_radius: float = 5.0													# радиус ударной волны (5 метров)
var slam_damage: int = 40 # урон от приземления
var slam_enemy_launch: float = 12.0

# --- БАЛАНС ОТХИЛА ОТ КРОВИ (ОБРАТНО ПРОПОРЦИОНАЛЬНО HP) ---
var blood_heal_min: int = 3 # Отхил при почти полном HP (90-100%)
var blood_heal_max: int = 11 # Максимальный отхил при критическом HP (< 15%)
var blood_heal_curve: float = 1.50 # Крутизна кривой (> 1.0 = сильнее бустит только на низком HP)
var trauma_duration: float = 0.90 # Длительность штрафа к лечению после получения урона (сек)
var trauma_heal_mult: float = 0.35 # Множитель отхила во время штрафа (35% от нормы — лезть в размен невыгодно!)


# --- ИГРОК: ДВИЖЕНИЕ ---
var player_walk_speed: float = 10.00 
var player_sprint_speed: float = 16.00 
var player_jump_force: float = 10.0
var player_gravity: float = 20.0
# --- ИГРОК: БОЙ И ХП ---
var player_max_hp: int = 100 
var punch_damage: int = 20 
var punch_delay: float = 0.20 
var punch_anim_speed: float = 2.8
var block_melee_mult: float = 0.30 # множитель урона в блок в ближнем бою
var blood_heal_amount: int = 10													# лечение от крови в упор
var blood_heal_range: float = 4.5

# --- ЩИТ И ПАРИРОВАНИЕ ---
var shield_max_pressure: float = 5.00 # максимум давления щита
var shield_recovery_rate: float = 2.50 # восстановление давления в сек
var parry_window: float = 0.22													# окно идеального парирования (сек)
var parry_boss_damage: int = 100												# урон парированием по боссу
var parry_speed_mult: float = 2.2												# ускорение отраженного снаряда
var released_bullet_dmg_mult: float = 0.34										# ~1/3 урона при срыве со щита

# --- УЛЬТА (ВЕТЕР) ---
var ult_push_force: float = 26.0												# сила отталкивания (~6 метров)
var ult_base_damage_mult: float = 0.5											# 0.5x урона руки при попадании
var ult_wall_slam_mult: float = 1.0												# 1x урон руки при ударе об стену

# --- НАСТРОЙКИ СНАРЯДОВ ПО ТИПАМ ВРАГОВ ---
var turret_bullet_speed: float = 32.0
var turret_bullet_damage: int = 20 
var turret_bullet_pressure: float = 1.50 
var turret_head_color: Color = Color(1.0, 0.9, 0.4)								# светло-желтый нос
var turret_tail_color: Color = Color(1.0, 0.15, 0.0)							# красный хвост

var boss_bullet_speed: float = 38.0
var boss_bullet_damage: int = 36
var boss_bullet_pressure: float = 3.0											# тяжелый снаряд босса пробивает щит за 2 выстрела!
var boss_head_color: Color = Color(1.0, 0.6, 1.0)								# бело-розовый нос
var boss_tail_color: Color = Color(0.65, 0.0, 1.0)								# фиолетовый хвост

# Цвета при парировании
var parry_head_color: Color = Color("ffffffff")
var parry_tail_color: Color = Color("000000ff")

# --- GAME FEEL (ТРЯСКА И ХИТСТОП) ---
var shake_block: float = 0.08													# слабая тряска при блоке
var shake_punch_hit: float = 0.22												# жесткая тряска при попадании ударом
var shake_damage: float = 0.35													# тряска при получении урона
var hitstop_duration: float = 0.1												# микро-пауза при попадании по врагу (сек)


# --- РАЗГОН ДО 110% ---
var overdrive_max: float = 110.0
var overdrive_decay: float = 4.0
var overdrive_per_kill: float = 15.0
var overdrive_per_parry: float = 25.0
var overdrive_speed_bonus: float = 1.45

# --- ВРАГИ И СНАРЯДЫ ---
var runner_hp: int = 60 
var runner_speed: float = 13.50 
var runner_melee_damage: int = 15 
var turret_hp: int = 75 
var bullet_speed: float = 32.0
var bullet_damage: int = 21
var bullet_pressure: float = 1.5

const HIDDEN_VARS = ["mouse_sensitivity", "master_volume"]

func get_debug_properties() -> Array:
	var list = []
	for prop in get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not prop.name in HIDDEN_VARS:
			if prop.type == TYPE_FLOAT or prop.type == TYPE_INT:
				list.append(prop)
	return list

func reset_defaults() -> void:
	var fresh = load("res://balance.gd").new()
	for prop in get_debug_properties():
		set(prop.name, fresh.get(prop.name))
	fresh.free()

var wind_base_damage: int = 10
var wind_wall_damage: int = 20
