extends Node

# --- УПРАВЛЕНИЕ И НАСТРОЙКИ ---
var mouse_sensitivity: float = 0.4
var master_volume: float = 1.0

# --- ИГРОК: ДВИЖЕНИЕ ---
var player_walk_speed: float = 10.0
var player_sprint_speed: float = 18.0
var player_jump_force: float = 10.0
var player_gravity: float = 20.0

# --- ИГРОК: БОЙ И ХП ---
var player_max_hp: int = 100
var punch_damage: int = 25
var punch_delay: float = 0.20
var punch_anim_speed: float = 2.8
var block_melee_mult: float = 0.2												# множитель урона в блок в ближнем бою
var blood_heal_amount: int = 10													# лечение от крови в упор
var blood_heal_range: float = 4.5

# --- ЩИТ И ПАРИРОВАНИЕ ---
var shield_max_pressure: float = 5.0											# максимум давления щита
var shield_recovery_rate: float = 2.5											# восстановление давления в сек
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
var turret_bullet_damage: int = 21
var turret_bullet_pressure: float = 1.5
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
var hitstop_duration: float = 0.2												# микро-пауза при попадании по врагу (сек)


# --- РАЗГОН ДО 110% ---
var overdrive_max: float = 110.0
var overdrive_decay: float = 4.0
var overdrive_per_kill: float = 15.0
var overdrive_per_parry: float = 25.0
var overdrive_speed_bonus: float = 1.45

# --- ВРАГИ И СНАРЯДЫ ---
var runner_hp: int = 50
var runner_speed: float = 9.5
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
