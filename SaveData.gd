extends Node

const SAVE_PATH := "user://coins_save.cfg"

# Список ID уже подобранных монеток (например: ["coin_1", "coin_2"])
var collected_ids: Array[String] = []

# Уровни прокачки (можно крутить туда-сюда без штрафа!)
var lvl_strength: int = 0      # +5 к урону кулаков за монету (макс 3)
var lvl_speed: int = 0         # +1.5 к скорости ходьбы/спринта за монету (макс 3)
var lvl_atk_speed: int = 0     # ускорение ударов на 15% за монету (макс 3)
var perk_parry_glow: bool = false  # 1 монета: жёлтый индикатор окна парирования на руке
var perk_mirror: bool = false      # 1 монета: зеркала от мотоцикла на руке (камера заднего вида!)
# Настройки графики и комфорта
var ps1_filter_enabled: bool = true
var screen_shake_enabled: bool = true


func _ready() -> void:
	load_data()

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

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "level_1_completed", level_1_completed)
	cfg.set_value("settings", "ps1_filter_enabled", ps1_filter_enabled)
	cfg.set_value("settings", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("progress", "collected_ids", collected_ids)
	cfg.set_value("upgrades", "lvl_strength", lvl_strength)
	cfg.set_value("upgrades", "lvl_speed", lvl_speed)
	cfg.set_value("upgrades", "lvl_atk_speed", lvl_atk_speed)
	cfg.set_value("upgrades", "perk_parry_glow", perk_parry_glow)
	cfg.set_value("upgrades", "perk_mirror", perk_mirror)
	cfg.save(SAVE_PATH)

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	var saved_ids = cfg.get_value("progress", "collected_ids", [])
	collected_ids.clear()
	for id in saved_ids:
		collected_ids.append(str(id))
	level_1_completed = bool(cfg.get_value("progress", "level_1_completed", false))
	ps1_filter_enabled = bool(cfg.get_value("settings", "ps1_filter_enabled", true))
	screen_shake_enabled = bool(cfg.get_value("settings", "screen_shake_enabled", true))
	lvl_strength = int(cfg.get_value("upgrades", "lvl_strength", 0))
	lvl_speed = int(cfg.get_value("upgrades", "lvl_speed", 0))
	lvl_atk_speed = int(cfg.get_value("upgrades", "lvl_atk_speed", 0))
	perk_parry_glow = bool(cfg.get_value("upgrades", "perk_parry_glow", false))
	perk_mirror = bool(cfg.get_value("upgrades", "perk_mirror", false))
var level_1_completed: bool = false

func mark_level_1_completed() -> void:
	if not level_1_completed:
		level_1_completed = true
		save_data()
