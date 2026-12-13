extends Control

@export_group("Иконки Арены")
@export var icon_heal: Texture2D
@export var icon_atk_spd: Texture2D
@export var icon_dmg: Texture2D
@export var icon_max_hp: Texture2D
@export var icon_speed: Texture2D
@export var icon_double_ult: Texture2D

@export_group("Иконки Протезов и Монет")
@export var icon_wind: Texture2D
@export var icon_jump: Texture2D
@export var icon_parry: Texture2D
@export var icon_mirror: Texture2D
@export var icon_refund: Texture2D

var cursor: ColorRect

var tab_btn_arena: Button
var tab_btn_prosthesis: Button
var tab_btn_coins: Button

var page_arena: VBoxContainer
var page_prosthesis: VBoxContainer
var page_coins: VBoxContainer

var is_arena_mode: bool = false

# Арена
var arena_points_label: Label
var arena_grid: GridContainer
var btn_cursed_gamble: Button
var curse_status_label: Label

# Протезы
var btn_combat: Button
var btn_jump: Button
var status_label: Label

# Монеты
var coins_header_label: Label
var coins_grid: GridContainer
var coin_tile_buttons: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	is_arena_mode = get_tree().current_scene.name == "Arena" or get_tree().current_scene.scene_file_path.to_lower().contains("arena")

	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.09)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 14)
	main_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(main_vbox)

	# --- ВЕРХНИЕ ВКЛАДКИ ---
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 10)
	tab_bar.custom_minimum_size.y = 56
	main_vbox.add_child(tab_bar)

	tab_btn_arena = Button.new()
	tab_btn_arena.text = "ARENA (0)"
	tab_btn_arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_btn_arena.add_theme_font_size_override("font_size", 24)
	tab_btn_arena.pressed.connect(func(): switch_tab(2))
	tab_btn_arena.visible = is_arena_mode
	_style_tile(tab_btn_arena, Color(1.0, 0.35, 0.2))
	tab_bar.add_child(tab_btn_arena)

	tab_btn_prosthesis = Button.new()
	tab_btn_prosthesis.text = "PROSTHESIS"
	tab_btn_prosthesis.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_btn_prosthesis.add_theme_font_size_override("font_size", 24)
	tab_btn_prosthesis.pressed.connect(func(): switch_tab(0))
	_style_tile(tab_btn_prosthesis, Color(0.2, 0.85, 1.0))
	tab_bar.add_child(tab_btn_prosthesis)

	tab_btn_coins = Button.new()
	tab_btn_coins.text = " COINS (0/5)"
	tab_btn_coins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_btn_coins.add_theme_font_size_override("font_size", 24)
	tab_btn_coins.pressed.connect(func(): switch_tab(1))
	_style_tile(tab_btn_coins, Color(1.0, 0.82, 0.15))
	tab_bar.add_child(tab_btn_coins)

	var content_center := CenterContainer.new()
	content_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_child(content_center)

	# ================= ВКЛАДКА 1: АРЕНА =================
	page_arena = VBoxContainer.new()
	page_arena.add_theme_constant_override("separation", 12)
	page_arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_center.add_child(page_arena)

	arena_points_label = Label.new()
	arena_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arena_points_label.add_theme_font_size_override("font_size", 26)
	arena_points_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.2))
	page_arena.add_child(arena_points_label)

	arena_grid = GridContainer.new()
	arena_grid.columns = 3
	arena_grid.add_theme_constant_override("h_separation", 14)
	arena_grid.add_theme_constant_override("v_separation", 14)
	arena_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_arena.add_child(arena_grid)

	var buffs := [
		{"id": "heal", "icon": "", "title": "FULL HEAL", "sub": "100% HP", "col": Color(1.0, 1.0, 1.0, 1.0), "tex": icon_heal},
		{"id": "atk_spd", "icon": "", "title": "ATK SPEED", "sub": "+20% FASTER", "col": Color(1.0, 1.0, 1.0, 1.0), "tex": icon_atk_spd},
		{"id": "dmg", "icon": "", "title": "STRENGTH", "sub": "+10 DAMAGE", "col": Color(1.0, 1.0, 1.0, 1.0), "tex": icon_dmg},
		{"id": "max_hp", "icon": "", "title": "MAX HP", "sub": "+25 HP", "col": Color(1.0, 1.0, 1.0, 1.0), "tex": icon_max_hp},
		{"id": "speed", "icon": "", "title": "AGILITY", "sub": "+15% SPEED", "col": Color(1.0, 1.0, 1.0, 1.0), "tex": icon_speed},
		{"id": "double_ult", "icon": "", "title": "DOUBLE ULT", "sub": "+30% CHANCE", "col": Color(1.0, 1.0, 1.0, 1.0), "tex": icon_double_ult}
	]

	for b in buffs:
		var tile := _make_square_tile(Vector2(236, 158), b.icon, b.title, b.sub, b.col, b.tex)
		var buff_id: String = b.id
		tile.pressed.connect(func(): _pick_arena_buff(buff_id))
		arena_grid.add_child(tile)

	btn_cursed_gamble = Button.new()
	btn_cursed_gamble.text = "☠  CURSED GAMBLE (FREE! HIGH RISK / HIGH REWARD)  ☠"
	btn_cursed_gamble.custom_minimum_size = Vector2(736, 54)
	btn_cursed_gamble.add_theme_font_size_override("font_size", 21)
	_style_tile(btn_cursed_gamble, Color(1.0, 0.2, 0.85))
	btn_cursed_gamble.pressed.connect(_roll_cursed_gamble)
	page_arena.add_child(btn_cursed_gamble)

	curse_status_label = Label.new()
	curse_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	curse_status_label.add_theme_font_size_override("font_size", 17)
	curse_status_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.85))
	page_arena.add_child(curse_status_label)
	# ================= ВКЛАДКА 2: ПРОТЕЗЫ =================
	page_prosthesis = VBoxContainer.new()
	page_prosthesis.add_theme_constant_override("separation", 18)
	page_prosthesis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_center.add_child(page_prosthesis)

	var prosth_row := HBoxContainer.new()
	prosth_row.add_theme_constant_override("separation", 24)
	prosth_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_prosthesis.add_child(prosth_row)

	btn_combat = _make_square_tile(Vector2(340, 310), "", "WIND BLAST", "PUSH ENEMIES\nINTO WALLS", Color(0.2, 0.85, 1.0), icon_wind)
	btn_combat.pressed.connect(func(): select_ult(0))
	prosth_row.add_child(btn_combat)

	btn_jump = _make_square_tile(Vector2(340, 310), "", "SKY THRUSTER", "SUPER JUMP\n& AIR SLAM", Color(1.0, 0.65, 0.15), icon_jump)
	btn_jump.pressed.connect(func(): select_ult(1))
	prosth_row.add_child(btn_jump)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 26)
	status_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	page_prosthesis.add_child(status_label)

	# ================= ВКЛАДКА 3: МОНЕТЫ =================
	page_coins = VBoxContainer.new()
	page_coins.add_theme_constant_override("separation", 12)
	page_coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_center.add_child(page_coins)

	coins_header_label = Label.new()
	coins_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coins_header_label.add_theme_font_size_override("font_size", 26)
	coins_header_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15))
	page_coins.add_child(coins_header_label)

	coins_grid = GridContainer.new()
	coins_grid.columns = 3
	coins_grid.add_theme_constant_override("h_separation", 14)
	coins_grid.add_theme_constant_override("v_separation", 14)
	coins_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_coins.add_child(coins_grid)

	var coin_cards := [
		{"id": "strength", "icon": "", "title": "STRENGTH", "col": Color(1.0, 1.0, 1.0, 1.0), "tex": icon_dmg},
		{"id": "speed", "icon": "", "title": "MOVE SPEED", "col": Color(1.0, 1.0, 1.0, 1.0), "tex": icon_speed},
		{"id": "atk_speed", "icon": "", "title": "ATK SPEED", "col": Color(1.0, 1.0, 1.0, 1.0), "tex": icon_atk_spd},
		{"id": "refund", "icon": "", "title": "REFUND ALL", "col": Color(1.0, 1.0, 1.0, 1.0), "tex": icon_refund}
	]

	for c in coin_cards:
		var cid: String = c.id
		var tile := _make_square_tile(Vector2(236, 185), c.icon, c.title, "", c.col, c.tex)
		tile.pressed.connect(func(): _on_coin_tile_clicked(cid))
		coins_grid.add_child(tile)
		coin_tile_buttons[cid] = tile

	cursor = ColorRect.new()
	cursor.size = Vector2(20, 20)
	cursor.color = Color(1.0, 0.2, 0.2)
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor.hide()
	add_child(cursor)

	switch_tab(2 if is_arena_mode else 0)
	update_all_ui()

func _make_square_tile(tile_size: Vector2, icon_txt: String, title_txt: String, sub_txt: String, accent: Color, custom_tex: Texture2D = null) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = tile_size
	_style_tile(btn, accent)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vbox)

	if custom_tex:
		var tex_rect := TextureRect.new()
		tex_rect.texture = custom_tex
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var img_size := 56.0 if tile_size.y < 250 else 96.0
		tex_rect.custom_minimum_size = Vector2(img_size, img_size)
		tex_rect.modulate = accent
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(tex_rect)
	else:
		var icon_lbl := Label.new()
		icon_lbl.name = "IconLabel"
		icon_lbl.text = icon_txt
		icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_lbl.add_theme_font_size_override("font_size", 46 if tile_size.y < 250 else 76)
		icon_lbl.add_theme_color_override("font_color", accent)
		icon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(icon_lbl)

	var title_lbl := Label.new()
	title_lbl.name = "TitleLabel"
	title_lbl.text = title_txt
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 22 if tile_size.y < 250 else 30)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.name = "SubLabel"
	sub_lbl.text = sub_txt
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 18 if tile_size.y < 250 else 22)
	sub_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.9))
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(sub_lbl)

	return btn

func _style_tile(btn: Button, accent: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.13, 0.19, 1.0)
	normal.border_width_left = 3
	normal.border_width_right = 3
	normal.border_width_top = 3
	normal.border_width_bottom = 3
	normal.border_color = accent * 0.7
	normal.corner_radius_top_left = 12
	normal.corner_radius_top_right = 12
	normal.corner_radius_bottom_left = 12
	normal.corner_radius_bottom_right = 12

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.18, 0.24, 0.35, 1.0)
	hover.border_color = accent

	var disabled_box := normal.duplicate() as StyleBoxFlat
	disabled_box.bg_color = Color(0.07, 0.08, 0.10, 0.65)
	disabled_box.border_color = Color(0.25, 0.25, 0.30, 0.4)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled_box)

func _on_coin_tile_clicked(cid: String) -> void:
	match cid:
		"strength":
			if SaveData.lvl_strength >= 3:
				SaveData.lvl_strength = 0
			elif SaveData.get_free_coins() > 0:
				SaveData.lvl_strength += 1
		"speed":
			if SaveData.lvl_speed >= 3:
				SaveData.lvl_speed = 0
			elif SaveData.get_free_coins() > 0:
				SaveData.lvl_speed += 1
		"atk_speed":
			if SaveData.lvl_atk_speed >= 3:
				SaveData.lvl_atk_speed = 0
			elif SaveData.get_free_coins() > 0:
				SaveData.lvl_atk_speed += 1
		"parry":
			if SaveData.perk_parry_glow:
				SaveData.perk_parry_glow = false
			elif SaveData.get_free_coins() > 0:
				SaveData.perk_parry_glow = true
		"mirror":
			if SaveData.perk_mirror:
				SaveData.perk_mirror = false
			elif SaveData.get_free_coins() > 0:
				SaveData.perk_mirror = true
		"refund":
			SaveData.reset_upgrades()

	SaveData.save_data()
	var p := get_tree().get_first_node_in_group("player")
	if p and p.has_method("apply_coin_upgrades"):
		p.apply_coin_upgrades()
	update_all_ui()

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
			SaveData.curse_name = "GLASS CANNON: +25 DMG & +30% ATK SPD, MAX HP = 40!"
			if player:
				player.hp = mini(player.hp, 40)
		1:
			SaveData.arena_bonus_speed += 4.5
			SaveData.curse_ice_feet = true
			SaveData.curse_name = "ICE BOOTS: +45% SPEED, ZERO FRICTION!"
		2:
			SaveData.arena_double_ult_chance = minf(0.95, SaveData.arena_double_ult_chance + 0.60)
			SaveData.curse_no_shield = true
			SaveData.curse_name = "PAPER SHIELD: +60% DOUBLE ULT, SHIELD BREAKS IN 1 HIT!"
		3:
			SaveData.arena_bonus_dmg += 15
			SaveData.curse_damage_taken_mult += 0.45
			SaveData.curse_name = "BLOOD PACT: +15 DMG, +45% DAMAGE TAKEN!"

	if player and player.has_method("update_hud"):
		player.update_hud(Color(0.9, 0.1, 0.8, 0.45))
	update_all_ui()

func switch_tab(tab_idx: int) -> void:
	page_prosthesis.visible = (tab_idx == 0)
	page_coins.visible = (tab_idx == 1)
	page_arena.visible = (tab_idx == 2)
	update_all_ui()

func select_ult(mode: int) -> void:
	Balance.ult_mode = mode
	update_all_ui()

func update_all_ui() -> void:
	if tab_btn_arena:
		tab_btn_arena.text = "⚔ ARENA (%d)" % SaveData.arena_reward_points
	if arena_points_label:
		arena_points_label.text = "PICK UPGRADE — POINTS: %d" % SaveData.arena_reward_points
	if arena_grid:
		for tile in arena_grid.get_children():
			if tile is Button:
				tile.disabled = (SaveData.arena_reward_points <= 0)
	if btn_cursed_gamble:
		btn_cursed_gamble.disabled = SaveData.curse_used_this_wave
		btn_cursed_gamble.text = "☠ CURSE ACCEPTED THIS WAVE ☠" if SaveData.curse_used_this_wave else "☠  CURSED GAMBLE (FREE! HIGH RISK)  ☠"
	if curse_status_label:
		curse_status_label.text = SaveData.curse_name if SaveData.curse_active else ""

	if status_label:
		status_label.text = "EQUIPPED: SKY THRUSTER" if Balance.ult_mode == 1 else "EQUIPPED: WIND BLAST"

	var total := SaveData.get_total_coins()
	var free := SaveData.get_free_coins()
	if tab_btn_coins:
		tab_btn_coins.text = "🪙 COINS (%d/%d)" % [free, total]
	if coins_header_label:
		coins_header_label.text = "CLICK TILE TO UPGRADE — FREE COINS: %d / %d" % [free, total]

	_set_tile_sub("strength", "LVL %d / 3 (+%d DMG)" % [SaveData.lvl_strength, SaveData.lvl_strength * 5])
	_set_tile_sub("speed", "LVL %d / 3 (+%.1f SPD)" % [SaveData.lvl_speed, SaveData.lvl_speed * 1.5])
	_set_tile_sub("atk_speed", "LVL %d / 3 (+%d%%)" % [SaveData.lvl_atk_speed, SaveData.lvl_atk_speed * 15])
	_set_tile_sub("parry", "ACTIVE (1 COIN)" if SaveData.perk_parry_glow else "OFF (1 COIN)")
	_set_tile_sub("mirror", "ACTIVE (1 COIN)" if SaveData.perk_mirror else "OFF (1 COIN)")
	_set_tile_sub("refund", "RESET ALL")

func _set_tile_sub(cid: String, txt: String) -> void:
	if coin_tile_buttons.has(cid):
		var sub := coin_tile_buttons[cid].find_child("SubLabel", true, false) as Label
		if sub:
			sub.text = txt

func update_arena_tab_ui() -> void:
	update_all_ui()

func show_cursor_at(pos: Vector2) -> void:
	if cursor:
		cursor.show()
		cursor.position = pos - cursor.size * 0.5

func hide_cursor() -> void:
	if cursor:
		cursor.hide()
