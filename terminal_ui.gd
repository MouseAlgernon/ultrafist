extends Control
## UI экрана терминала. Сцена: terminal_ui.tscn

const ROWS := "Margin/MainVBox/ContentCenter/PageCoins/"

@onready var tab_btn_prosthesis: Button = %TabProsthesis
@onready var tab_btn_coins: Button = %TabCoins
@onready var page_prosthesis: VBoxContainer = %PageProsthesis
@onready var page_coins: VBoxContainer = %PageCoins

@onready var btn_combat: Button = %BtnCombat
@onready var btn_jump: Button = %BtnJump
@onready var status_label: Label = %StatusLabel

@onready var coins_header_label: Label = %CoinsHeader
@onready var btn_parry_toggle: Button = %BtnParry
@onready var btn_mirror_toggle: Button = %BtnMirror
@onready var btn_reset: Button = %BtnReset
@onready var cursor: ColorRect = %Cursor

@onready var val_str_label: Label = get_node(ROWS + "RowStrength/Value")
@onready var val_spd_label: Label = get_node(ROWS + "RowSpeed/Value")
@onready var val_atk_label: Label = get_node(ROWS + "RowAtkSpeed/Value")

var active_tab: int = 0


func _ready() -> void:
	tab_btn_prosthesis.pressed.connect(switch_tab.bind(0))
	tab_btn_coins.pressed.connect(switch_tab.bind(1))

	btn_combat.pressed.connect(select_ult.bind(0))
	btn_jump.pressed.connect(select_ult.bind(1))

	_connect_row("RowStrength", "strength")
	_connect_row("RowSpeed", "speed")
	_connect_row("RowAtkSpeed", "atk_speed")

	btn_parry_toggle.pressed.connect(_toggle_parry)
	btn_mirror_toggle.pressed.connect(_toggle_mirror)
	btn_reset.pressed.connect(func():
		SaveData.reset_upgrades()
		_commit_upgrades()
	)

	switch_tab(0)
	update_all_ui()


func _connect_row(row_name: String, stat: String) -> void:
	var row := get_node(ROWS + row_name)
	row.get_node("BtnMinus").pressed.connect(_change_stat.bind(stat, -1))
	row.get_node("BtnPlus").pressed.connect(_change_stat.bind(stat, 1))


# --- Курсор (вызывается из terminal.gd) ---
func show_cursor_at(pos: Vector2) -> void:
	cursor.show()
	cursor.position = pos - cursor.size * 0.5


func hide_cursor() -> void:
	cursor.hide()


# --- Логика ---
func _toggle_parry() -> void:
	if SaveData.perk_parry_glow:
		SaveData.perk_parry_glow = false
		_commit_upgrades()
	elif SaveData.get_free_coins() > 0:
		SaveData.perk_parry_glow = true
		_commit_upgrades()


func _toggle_mirror() -> void:
	if SaveData.perk_mirror:
		SaveData.perk_mirror = false
		_commit_upgrades()
	elif SaveData.get_free_coins() > 0:
		SaveData.perk_mirror = true
		_commit_upgrades()


func _change_stat(stat_name: String, delta_val: int) -> void:
	if delta_val > 0 and SaveData.get_free_coins() <= 0:
		return
	match stat_name:
		"strength":
			if delta_val < 0 and SaveData.lvl_strength <= 0: return
			if delta_val > 0 and SaveData.lvl_strength >= 3: return
			SaveData.lvl_strength += delta_val
		"speed":
			if delta_val < 0 and SaveData.lvl_speed <= 0: return
			if delta_val > 0 and SaveData.lvl_speed >= 3: return
			SaveData.lvl_speed += delta_val
		"atk_speed":
			if delta_val < 0 and SaveData.lvl_atk_speed <= 0: return
			if delta_val > 0 and SaveData.lvl_atk_speed >= 3: return
			SaveData.lvl_atk_speed += delta_val
	_commit_upgrades()


func _commit_upgrades() -> void:
	SaveData.save_data()
	var p := get_tree().get_first_node_in_group("player")
	if p and p.has_method("apply_coin_upgrades"):
		p.apply_coin_upgrades()
	update_all_ui()


func switch_tab(tab_idx: int) -> void:
	active_tab = tab_idx
	page_prosthesis.visible = (tab_idx == 0)
	page_coins.visible = (tab_idx == 1)

	tab_btn_prosthesis.modulate = Color(1.0, 1.0, 1.0) if tab_idx == 0 else Color(0.55, 0.6, 0.7)
	tab_btn_coins.modulate = Color(1.0, 0.9, 0.3) if tab_idx == 1 else Color(0.55, 0.6, 0.7)
	update_all_ui()


func select_ult(mode: int) -> void:
	Balance.ult_mode = mode
	update_all_ui()


func update_all_ui() -> void:
	status_label.text = "EQUIPPED: SKY THRUSTER" if Balance.ult_mode == 1 else "EQUIPPED: WIND BLAST"

	var total := SaveData.get_total_coins()
	var free := SaveData.get_free_coins()

	tab_btn_coins.text = "  [ COINS (%d/%d) ]  " % [free, total]
	coins_header_label.text = "FREE COINS: %d  (FOUND: %d / 5)" % [free, total]

	val_str_label.text = "%d / 3" % SaveData.lvl_strength
	val_spd_label.text = "%d / 3" % SaveData.lvl_speed
	val_atk_label.text = "%d / 3" % SaveData.lvl_atk_speed

	btn_parry_toggle.text = "PARRY HAND GLOW (1 COIN): " + ("ON" if SaveData.perk_parry_glow else "OFF")
	btn_parry_toggle.modulate = Color(1.0, 0.9, 0.2) if SaveData.perk_parry_glow else Color.WHITE

	btn_mirror_toggle.text = "MOTO MIRROR ON HAND (1 COIN): " + ("ON" if SaveData.perk_mirror else "OFF")
	btn_mirror_toggle.modulate = Color(0.4, 0.95, 1.0) if SaveData.perk_mirror else Color.WHITE
