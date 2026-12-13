extends Node

const SAVE_PATH := "user://coins_save.cfg"

# Прогресс прохождения и рекорды (сохраняются навсегда)
var level_1_completed: bool = false
var best_arena_waves: int = 0
var arena_kills: int = 0
var collected_ids: Array[String] = []

# Постоянные улучшения за монеты
var lvl_strength: int = 0
var lvl_speed: int = 0
var lvl_atk_speed: int = 0
var perk_parry_glow: bool = false
var perk_mirror: bool = false

# Настройки графики и комфорта
var ps1_filter_enabled: bool = true
var screen_shake_enabled: bool = true


var vol_master: float = 0.8
var vol_music: float = 0.7
var vol_sfx: float = 0.9


# Временные баффы и проклятия текущего забега на арене
var arena_reward_points: int = 0
var arena_bonus_dmg: int = 0
var arena_bonus_atk_spd: float = 0.0
var arena_bonus_max_hp: int = 0
var arena_bonus_speed: float = 0.0
var arena_double_ult_chance: float = 0.0

var curse_active: bool = false
var curse_name: String = ""
var curse_glass_cannon: bool = false
var curse_ice_feet: bool = false
var curse_no_shield: bool = false
var curse_damage_taken_mult: float = 1.0
var curse_used_this_wave: bool = false

func _ready() -> void:
	load_data()

func mark_level_1_completed() -> void:
	if not level_1_completed:
		level_1_completed = true
		save_data()

func submit_arena_score(waves_cleared: int) -> bool:
	if waves_cleared > best_arena_waves:
		best_arena_waves = waves_cleared
		save_data()
		return true
	return false

func get_total_coins() -> int:
	return collected_ids.size()

func get_spent_coins() -> int:
	var spent := lvl_strength + lvl_speed + lvl_atk_speed
	if perk_parry_glow:
		spent += 1
	if perk_mirror:
		spent += 1
	return spent

func get_free_coins() -> int:
	return maxi(0, get_total_coins() - get_spent_coins())

func collect_coin(coin_id: String) -> void:
	if not (coin_id in collected_ids):
		collected_ids.append(coin_id)
		save_data()

func reset_upgrades() -> void:
	lvl_strength = 0
	lvl_speed = 0
	lvl_atk_speed = 0
	perk_parry_glow = false
	perk_mirror = false
	save_data()

func reset_arena_buffs() -> void:
	arena_kills = 0
	arena_reward_points = 0
	arena_bonus_dmg = 0
	arena_bonus_atk_spd = 0.0
	arena_bonus_max_hp = 0
	arena_bonus_speed = 0.0
	arena_double_ult_chance = 0.0
	curse_active = false
	curse_name = ""
	curse_glass_cannon = false
	curse_ice_feet = false
	curse_no_shield = false
	curse_damage_taken_mult = 1.0
	curse_used_this_wave = false

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "vol_master", vol_master)
	cfg.set_value("settings", "vol_music", vol_music)
	cfg.set_value("settings", "vol_sfx", vol_sfx)
	cfg.set_value("progress", "level_1_completed", level_1_completed)
	cfg.set_value("progress", "best_arena_waves", best_arena_waves)
	cfg.set_value("progress", "collected_ids", collected_ids)
	cfg.set_value("upgrades", "lvl_strength", lvl_strength)
	cfg.set_value("upgrades", "lvl_speed", lvl_speed)
	cfg.set_value("upgrades", "lvl_atk_speed", lvl_atk_speed)
	cfg.set_value("upgrades", "perk_parry_glow", perk_parry_glow)
	cfg.set_value("upgrades", "perk_mirror", perk_mirror)
	cfg.set_value("settings", "ps1_filter_enabled", ps1_filter_enabled)
	cfg.set_value("settings", "screen_shake_enabled", screen_shake_enabled)
	cfg.save(SAVE_PATH)

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	level_1_completed = bool(cfg.get_value("progress", "level_1_completed", false))
	best_arena_waves = int(cfg.get_value("progress", "best_arena_waves", 0))
	var saved_ids = cfg.get_value("progress", "collected_ids", [])
	collected_ids.clear()
	for id in saved_ids:
		collected_ids.append(str(id))
	vol_master = float(cfg.get_value("settings", "vol_master", 0.8))
	vol_music = float(cfg.get_value("settings", "vol_music", 0.7))
	vol_sfx = float(cfg.get_value("settings", "vol_sfx", 0.9))
	lvl_strength = int(cfg.get_value("upgrades", "lvl_strength", 0))
	lvl_speed = int(cfg.get_value("upgrades", "lvl_speed", 0))
	lvl_atk_speed = int(cfg.get_value("upgrades", "lvl_atk_speed", 0))
	perk_parry_glow = bool(cfg.get_value("upgrades", "perk_parry_glow", false))
	perk_mirror = bool(cfg.get_value("upgrades", "perk_mirror", false))
	ps1_filter_enabled = bool(cfg.get_value("settings", "ps1_filter_enabled", true))
	screen_shake_enabled = bool(cfg.get_value("settings", "screen_shake_enabled", true))
