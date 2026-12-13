extends Control
## Меню улучшений. Вся вёрстка живёт в upgrade_menu.tscn, здесь только логика.
##
## Как это связано со сценой:
##  - Узлы с unique name (%Имя) можно переставлять по дереву как угодно.
##  - Кнопки баффов арены — дети %BuffList. Id баффа берётся из Metadata -> buff_id.
##  - Строки статов — дети %StatRows. Id берётся из Metadata -> stat_id,
##    внутри строки должны быть узлы Minus, Value, Plus.
##    Id "strength" -> SaveData.lvl_strength, "speed" -> lvl_speed и т.д.
##  - Хочешь новый бафф или стат — просто продублируй кнопку/строку в сцене
##    и поменяй метадату (для нового баффа добавь ветку в _pick_arena_buff).

@export var max_stat_level: int = 3

@onready var tab_btn_arena: Button = %TabArena
@onready var tab_btn_prosthesis: Button = %TabProsthesis
@onready var tab_btn_coins: Button = %TabCoins

@onready var page_arena: Control = %PageArena
@onready var page_prosthesis: Control = %PageProsthesis
@onready var page_coins: Control = %PageCoins

# Арена
@onready var arena_points_label: Label = %ArenaPointsLabel
@onready var buff_list: Control = %BuffList
@onready var btn_cursed_gamble: Button = %CursedGambleButton
@onready var curse_status_label: Label = %CurseStatusLabel

# Протезы
@onready var btn_combat: Button = %BtnCombat
@onready var btn_jump: Button = %BtnJump
@onready var status_label: Label = %StatusLabel

# Монеты
@onready var coins_header_label: Label = %CoinsHeaderLabel
@onready var stat_rows: Control = %StatRows
@onready var btn_parry_toggle: Button = %BtnParryToggle
@onready var btn_mirror_toggle: Button = %BtnMirrorToggle
@onready var btn_refund: Button = %BtnRefund

@onready var cursor: ColorRect = %Cursor

var is_arena_mode: bool = false
var stat_value_labels: Dictionary = {} # stat_id -> Label


func _ready() -> void:
	var scene := get_tree().current_scene
	is_arena_mode = scene.name == "Arena" or scene.scene_file_path.to_lower().contains("arena")

	# Вкладки
	tab_btn_arena.visible = is_arena_mode
	tab_btn_arena.pressed.connect(switch_tab.bind(2))
	tab_btn_prosthesis.pressed.connect(switch_tab.bind(0))
	tab_btn_coins.pressed.connect(switch_tab.bind(1))

	# Баффы арены
	for btn in buff_list.get_children():
		if btn is Button and btn.has_meta("buff_id"):
			btn.pressed.connect(_pick_arena_buff.bind(String(btn.get_meta("buff_id"))))
	btn_cursed_gamble.pressed.connect(_roll_cursed_gamble)

	# Протезы
	btn_combat.pressed.connect(select_ult.bind(0))
	btn_jump.pressed.connect(select_ult.bind(1))

	# Статы монет
	for row in stat_rows.get_children():
		if not row.has_meta("stat_id"):
			continue
		var stat_id := String(row.get_meta("stat_id"))
		row.get_node("Minus").pressed.connect(_change_stat.bind(stat_id, -1))
		row.get_node("Plus").pressed.connect(_change_stat.bind(stat_id, 1))
		stat_value_labels[stat_id] = row.get_node("Value")

	btn_parry_toggle.pressed.connect(_toggle_parry_glow)
	btn_mirror_toggle.pressed.connect(_toggle_mirror)
	btn_refund.pressed.connect(_refund_all)

	cursor.hide()
	switch_tab(2 if is_arena_mode else 0)
	update_all_ui()


# ================= АРЕНА =================
func _pick_arena_buff(buff_id: String) -> void:
	if SaveData.arena_reward_points <= 0:
		return
	SaveData.arena_reward_points -= 1

	var player := get_tree().get_first_node_in_group("player")
	match buff_id:
		"heal":
			if player and player.has_method("revive"):
				player.revive()
		"atk_spd":
			SaveData.arena_bonus_atk_spd += 0.20
		"dmg":
			SaveData.arena_bonus_dmg += 10
		"max_hp":
			SaveData.arena_bonus_max_hp += 25
			if player and player.has_method("heal"):
				player.heal(25)
		"speed":
			SaveData.arena_bonus_speed += 1.5
		"double_ult":
			SaveData.arena_double_ult_chance = minf(0.95, SaveData.arena_double_ult_chance + 0.30)

	if player and player.has_method("update_hud"):
		player.update_hud(Color(1.0, 0.85, 0.2, 0.3))
	update_all_ui()


func _roll_cursed_gamble() -> void:
	if SaveData.curse_used_this_wave:
		return
	SaveData.curse_used_this_wave = true
	SaveData.curse_active = true

	var player := get_tree().get_first_node_in_group("player")
	var roll := randi() % 4
	match roll:
		0:
			SaveData.arena_bonus_dmg += 25
			SaveData.arena_bonus_atk_spd += 0.30
			SaveData.curse_glass_cannon = true
			SaveData.curse_name = "GLASS CANNON: +25 DMG & +30% ATK SPD, BUT MAX HP = 40!"
			if player:
				player.hp = mini(player.hp, 40)
		1:
			SaveData.arena_bonus_speed += 4.5
			SaveData.curse_ice_feet = true
			SaveData.curse_name = "ICE BOOTS: +45% SPEED, BUT ZERO FRICTION (SLIPPERY)!"
		2:
			SaveData.arena_double_ult_chance = minf(0.95, SaveData.arena_double_ult_chance + 0.60)
			SaveData.curse_no_shield = true
			SaveData.curse_name = "PAPER SHIELD: +60% DOUBLE ULT, BUT SHIELD BREAKS IN 1 HIT!"
		3:
			SaveData.arena_bonus_dmg += 15
			SaveData.curse_damage_taken_mult += 0.45
			SaveData.curse_name = "BLOOD PACT: +15 DMG, BUT +45% DAMAGE TAKEN!"

	if player and player.has_method("update_hud"):
		player.update_hud(Color(0.9, 0.1, 0.8, 0.45))
	update_all_ui()


# ================= МОНЕТЫ =================
func _change_stat(stat_id: String, delta_val: int) -> void:
	var key := "lvl_" + stat_id
	var current = SaveData.get(key)
	if current == null:
		push_warning("SaveData has no property '%s'" % key)
		return
	if delta_val > 0 and SaveData.get_free_coins() <= 0:
		return
	if delta_val < 0 and current <= 0:
		return
	if delta_val > 0 and current >= max_stat_level:
		return
	SaveData.set(key, current + delta_val)
	_commit_coin_upgrades()


func _toggle_parry_glow() -> void:
	if SaveData.perk_parry_glow:
		SaveData.perk_parry_glow = false
	elif SaveData.get_free_coins() > 0:
		SaveData.perk_parry_glow = true
	else:
		return
	_commit_coin_upgrades()


func _toggle_mirror() -> void:
	if SaveData.perk_mirror:
		SaveData.perk_mirror = false
	elif SaveData.get_free_coins() > 0:
		SaveData.perk_mirror = true
	else:
		return
	_commit_coin_upgrades()


func _refund_all() -> void:
	SaveData.reset_upgrades()
	_commit_coin_upgrades()


func _commit_coin_upgrades() -> void:
	SaveData.save_data()
	var p := get_tree().get_first_node_in_group("player")
	if p and p.has_method("apply_coin_upgrades"):
		p.apply_coin_upgrades()
	update_all_ui()


# ================= ВКЛАДКИ И ПРОТЕЗЫ =================
func switch_tab(tab_idx: int) -> void:
	page_prosthesis.visible = (tab_idx == 0)
	page_coins.visible = (tab_idx == 1)
	page_arena.visible = (tab_idx == 2)
	update_all_ui()


func select_ult(mode: int) -> void:
	Balance.ult_mode = mode
	update_all_ui()


# ================= ОБНОВЛЕНИЕ ТЕКСТОВ =================
func update_all_ui() -> void:
	# Арена
	tab_btn_arena.text = "[ ARENA (%d) ]" % SaveData.arena_reward_points
	arena_points_label.text = "AVAILABLE UPGRADES: %d" % SaveData.arena_reward_points
	for child in buff_list.get_children():
		if child is Button:
			child.disabled = (SaveData.arena_reward_points <= 0)
	btn_cursed_gamble.disabled = SaveData.curse_used_this_wave
	btn_cursed_gamble.text = "☠ CURSE ACCEPTED THIS WAVE ☠" if SaveData.curse_used_this_wave else "☠ CURSED GAMBLE (FREE! HIGH RISK) ☠"
	curse_status_label.text = SaveData.curse_name if SaveData.curse_active else ""

	# Протезы
	status_label.text = "EQUIPPED: SKY THRUSTER" if Balance.ult_mode == 1 else "EQUIPPED: WIND BLAST"

	# Монеты
	var total := SaveData.get_total_coins()
	var free := SaveData.get_free_coins()
	tab_btn_coins.text = "[ COINS (%d/%d) ]" % [free, total]
	coins_header_label.text = "FREE COINS: %d  (FOUND: %d / 5)" % [free, total]
	for stat_id in stat_value_labels:
		var lvl = SaveData.get("lvl_" + stat_id)
		stat_value_labels[stat_id].text = "%d / %d" % [lvl if lvl != null else 0, max_stat_level]
	btn_parry_toggle.text = "PARRY HAND GLOW (1 COIN): " + ("ON" if SaveData.perk_parry_glow else "OFF")
	btn_mirror_toggle.text = "MOTO MIRROR ON HAND (1 COIN): " + ("ON" if SaveData.perk_mirror else "OFF")


func update_arena_tab_ui() -> void:
	update_all_ui()


# ================= ВИРТУАЛЬНЫЙ КУРСОР =================
func show_cursor_at(pos: Vector2) -> void:
	cursor.show()
	cursor.position = pos - cursor.size * 0.5


func hide_cursor() -> void:
	cursor.hide()
