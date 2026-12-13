extends Control

signal closed

const ACTIONS = {
	"Mv_forward": "Move Forward",
	"Mv_backward": "Move Backward",
	"Mv_left": "Move Left",
	"Mv_right": "Move Right",
	"Ab_jump": "Jump",
	"Md_run": "Sprint",
	"Ab_ult": "Ultimate (Wind)",
	"Ab_slide": "Slide / Slam"
}

const LEVELS_DIR = "res://levels/"

var waiting_for_action: String = ""
var active_remap_btn: Button = null
var balance_list: VBoxContainer

func _ready() -> void:
	
	
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.8)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 500)
	center.add_child(panel)

	var main_vbox = VBoxContainer.new()
	panel.add_child(main_vbox)

	var tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 22)
	main_vbox.add_child(tabs)

	# Вкладка 1: Настройки и управление
	var controls_scroll = ScrollContainer.new()
	controls_scroll.name = "Controls & Video"
	tabs.add_child(controls_scroll)
	var controls_list = VBoxContainer.new()
	controls_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_scroll.add_child(controls_list)
	build_controls_ui(controls_list)

	# Вкладка 2: Дебаг Баланс
	var balance_scroll = ScrollContainer.new()
	balance_scroll.name = "Debug Balance"
	tabs.add_child(balance_scroll)
	balance_list = VBoxContainer.new()
	balance_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	balance_scroll.add_child(balance_list)
	build_debug_balance_ui()

	# Вкладка 3: Уровни
	var levels_scroll = ScrollContainer.new()
	levels_scroll.name = "Levels"
	tabs.add_child(levels_scroll)
	var levels_list = VBoxContainer.new()
	levels_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	levels_scroll.add_child(levels_list)
	build_levels_ui(levels_list)

	var back_btn = Button.new()
	back_btn.text = "Back"
	back_btn.custom_minimum_size.y = 48
	back_btn.add_theme_font_size_override("font_size", 22)
	back_btn.pressed.connect(func():
		waiting_for_action = ""
		closed.emit()
		queue_free()
	)
	main_vbox.add_child(back_btn)

func build_controls_ui(list: VBoxContainer) -> void:

	var gfx_row = HBoxContainer.new()
	var gfx_lbl = Label.new()
	gfx_lbl.text = "Graphics Quality"
	gfx_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gfx_lbl.add_theme_font_size_override("font_size", 20)

	var gfx_btn = Button.new()
	gfx_btn.custom_minimum_size.x = 220
	gfx_btn.add_theme_font_size_override("font_size", 18)
	gfx_btn.text = "HIGH (Glow)" if Balance.graphics_high else "LOW (Web / Fast)"
	gfx_btn.pressed.connect(func():
		Balance.graphics_high = not Balance.graphics_high
		Balance.apply_graphics_settings()
		gfx_btn.text = "HIGH (Glow)" if Balance.graphics_high else "LOW (Web / Fast)"
	)
	gfx_row.add_child(gfx_lbl)
	gfx_row.add_child(gfx_btn)
	list.add_child(gfx_row)

	_add_volume_slider(list, "Master Volume", SaveData.vol_master, func(val: float):
		SaveData.vol_master = val
		SaveData.save_data()
		AudioManager.apply_volumes()
	)
	_add_volume_slider(list, "Music Volume", SaveData.vol_music, func(val: float):
		SaveData.vol_music = val
		SaveData.save_data()
		AudioManager.apply_volumes()
	)
	_add_volume_slider(list, "SFX Volume", SaveData.vol_sfx, func(val: float):
		SaveData.vol_sfx = val
		SaveData.save_data()
		AudioManager.apply_volumes()
	)


	var sens_row = HBoxContainer.new()
	var sens_lbl = Label.new()
	sens_lbl.text = "Sensitivity: " + str(snapped(Balance.mouse_sensitivity, 0.05))
	sens_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sens_lbl.add_theme_font_size_override("font_size", 20)


	var ps1_row = HBoxContainer.new()
	var ps1_lbl = Label.new()
	ps1_lbl.text = "PS1 Retro Filter"
	ps1_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ps1_lbl.add_theme_font_size_override("font_size", 20)

	var ps1_btn = Button.new()
	ps1_btn.custom_minimum_size.x = 220
	ps1_btn.add_theme_font_size_override("font_size", 18)
	ps1_btn.text = "ON" if SaveData.ps1_filter_enabled else "OFF"
	ps1_btn.pressed.connect(func():
		SaveData.ps1_filter_enabled = not SaveData.ps1_filter_enabled
		SaveData.save_data()
		ps1_btn.text = "ON" if SaveData.ps1_filter_enabled else "OFF"
		var p = get_tree().get_first_node_in_group("player")
		if p and p.has_method("apply_user_settings"):
			p.apply_user_settings()
	)
	ps1_row.add_child(ps1_lbl)
	ps1_row.add_child(ps1_btn)
	list.add_child(ps1_row)

	var shake_row = HBoxContainer.new()
	var shake_lbl = Label.new()
	shake_lbl.text = "Camera Shake"
	shake_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_lbl.add_theme_font_size_override("font_size", 20)

	var shake_btn = Button.new()
	shake_btn.custom_minimum_size.x = 220
	shake_btn.add_theme_font_size_override("font_size", 18)
	shake_btn.text = "ON" if SaveData.screen_shake_enabled else "OFF"
	shake_btn.pressed.connect(func():
		SaveData.screen_shake_enabled = not SaveData.screen_shake_enabled
		SaveData.save_data()
		shake_btn.text = "ON" if SaveData.screen_shake_enabled else "OFF"
		var p = get_tree().get_first_node_in_group("player")
		if p and p.has_method("apply_user_settings"):
			p.apply_user_settings()
	)
	shake_row.add_child(shake_lbl)
	shake_row.add_child(shake_btn)
	list.add_child(shake_row)

	var sens_slider = HSlider.new()
	sens_slider.min_value = 0.05
	sens_slider.max_value = 2.0
	sens_slider.step = 0.05
	sens_slider.value = Balance.mouse_sensitivity
	sens_slider.custom_minimum_size.x = 220
	sens_slider.value_changed.connect(func(val):
		Balance.mouse_sensitivity = val
		sens_lbl.text = "Sensitivity: " + str(snapped(val, 0.05))
	)
	sens_row.add_child(sens_lbl)
	sens_row.add_child(sens_slider)
	list.add_child(sens_row)


	for action in ACTIONS:
		if not InputMap.has_action(action):
			continue
		var row = HBoxContainer.new()
		var lbl = Label.new()
		lbl.text = ACTIONS[action]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 20)

		var btn = Button.new()
		btn.custom_minimum_size.x = 220
		btn.add_theme_font_size_override("font_size", 18)
		var events = InputMap.action_get_events(action)
		btn.text = events[0].as_text() if events.size() > 0 else "Unassigned"
		btn.pressed.connect(func():
			waiting_for_action = action
			active_remap_btn = btn
			btn.text = "[ Press any key... ]"
		)
		row.add_child(lbl)
		row.add_child(btn)
		list.add_child(row)

func build_debug_balance_ui() -> void:
	for child in balance_list.get_children():
		child.queue_free()

	var reset_btn = Button.new()
	reset_btn.text = "Reset Default Balance"
	reset_btn.add_theme_font_size_override("font_size", 20)
	reset_btn.pressed.connect(func():
		Balance.reset_defaults()
		build_debug_balance_ui()
	)
	balance_list.add_child(reset_btn)

	for prop in Balance.get_debug_properties():
		var row = HBoxContainer.new()
		var lbl = Label.new()
		lbl.text = prop.name
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 20)

		var spin = SpinBox.new()
		spin.custom_minimum_size.x = 150
		spin.min_value = -999.0
		spin.max_value = 9999.0
		spin.step = 1.0 if prop.type == TYPE_INT else 0.05
		spin.value = Balance.get(prop.name)
		spin.value_changed.connect(func(val):
			Balance.set(prop.name, int(val) if prop.type == TYPE_INT else val)
		)
		row.add_child(lbl)
		row.add_child(spin)
		balance_list.add_child(row)

func _input(event: InputEvent) -> void:
	if waiting_for_action != "" and event is InputEventKey and event.pressed:
		InputMap.action_erase_events(waiting_for_action)
		InputMap.action_add_event(waiting_for_action, event)
		if active_remap_btn:
			active_remap_btn.text = event.as_text_physical_keycode()
		waiting_for_action = ""
		active_remap_btn = null
		get_viewport().set_input_as_handled()

func build_levels_ui(list: VBoxContainer) -> void:
	var dir = DirAccess.open(LEVELS_DIR)
	if not dir:
		var err_lbl = Label.new()
		err_lbl.text = "Folder not found: " + LEVELS_DIR
		list.add_child(err_lbl)
		return

	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		var clean_name = file_name.trim_suffix(".remap")
		if not dir.current_is_dir() and clean_name.ends_with(".tscn"):
			var full_path = LEVELS_DIR.path_join(clean_name)
			var btn = Button.new()
			btn.text = "Load: " + clean_name.get_basename()
			btn.custom_minimum_size.y = 44
			btn.add_theme_font_size_override("font_size", 20)
			btn.pressed.connect(func():
				get_tree().paused = false
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				get_tree().change_scene_to_file(full_path)
			)
			list.add_child(btn)
		file_name = dir.get_next()

func _add_volume_slider(parent: VBoxContainer, title_txt: String, init_val: float, on_changed: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = title_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 20)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = init_val
	slider.custom_minimum_size = Vector2(220, 32)
	slider.value_changed.connect(func(v: float):
		on_changed.call(v)
	)

	row.add_child(lbl)
	row.add_child(slider)
	parent.add_child(row)
