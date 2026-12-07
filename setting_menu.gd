extends Control

signal closed

const ACTIONS = {
	"Mv_forward": "Вперед",
	"Mv_backward": "Назад",
	"Mv_left": "Влево",
	"Mv_right": "Вправо",
	"Ab_jump": "Прыжок",
	"Md_run": "Бег / Рывок",
	"Ab_ult": "Ульта (Ветер)"
}

var waiting_for_action: String = ""
var active_remap_btn: Button = null
var balance_list: VBoxContainer

func _ready() -> void:															# строим меню строго по центру экрана
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Затемнение фона
	var bg = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.8)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Центрирующий контейнер (не дает окну уехать за экран)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 500)
	center.add_child(panel)

	var main_vbox = VBoxContainer.new()
	panel.add_child(main_vbox)

	# Вкладки
	var tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 22)
	main_vbox.add_child(tabs)

	# Вкладка 1: Управление
	var controls_scroll = ScrollContainer.new()
	controls_scroll.name = "Управление"
	tabs.add_child(controls_scroll)
	var controls_list = VBoxContainer.new()
	controls_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_scroll.add_child(controls_list)
	build_controls_ui(controls_list)

	# Вкладка 2: Дебаг Баланс
	var balance_scroll = ScrollContainer.new()
	balance_scroll.name = "Дебаг Баланс"
	tabs.add_child(balance_scroll)
	balance_list = VBoxContainer.new()
	balance_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	balance_scroll.add_child(balance_list)
	build_debug_balance_ui()
	
		# Вкладка 3: Уровни (для быстрого перехода при разработке)
	var levels_scroll = ScrollContainer.new()
	levels_scroll.name = "Уровни"
	tabs.add_child(levels_scroll)
	var levels_list = VBoxContainer.new()
	levels_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	levels_scroll.add_child(levels_list)
	build_levels_ui(levels_list)


	# Кнопка Назад
	var back_btn = Button.new()
	back_btn.text = "Назад"
	back_btn.custom_minimum_size.y = 48
	back_btn.add_theme_font_size_override("font_size", 22)
	back_btn.pressed.connect(func():
		waiting_for_action = ""
		closed.emit()
		queue_free()
	)
	main_vbox.add_child(back_btn)

func build_controls_ui(list: VBoxContainer) -> void:
	# Чувствительность мыши
	var sens_row = HBoxContainer.new()
	var sens_lbl = Label.new()
	sens_lbl.text = "Чувствительность: " + str(snapped(Balance.mouse_sensitivity, 0.05))
	sens_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sens_lbl.add_theme_font_size_override("font_size", 20)
	
	var sens_slider = HSlider.new()
	sens_slider.min_value = 0.05
	sens_slider.max_value = 2.0
	sens_slider.step = 0.05
	sens_slider.value = Balance.mouse_sensitivity
	sens_slider.custom_minimum_size.x = 220
	sens_slider.value_changed.connect(func(val):
		Balance.mouse_sensitivity = val
		sens_lbl.text = "Чувствительность: " + str(snapped(val, 0.05))
	)
	sens_row.add_child(sens_lbl)
	sens_row.add_child(sens_slider)
	list.add_child(sens_row)

	# Кнопки переназначения клавиш
	for action in ACTIONS:
		var row = HBoxContainer.new()
		var lbl = Label.new()
		lbl.text = ACTIONS[action]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 20)
		
		var btn = Button.new()
		btn.custom_minimum_size.x = 200
		btn.add_theme_font_size_override("font_size", 18)
		var events = InputMap.action_get_events(action)
		btn.text = events[0].as_text() if events.size() > 0 else "Не назначено"
		btn.pressed.connect(func():
			waiting_for_action = action
			active_remap_btn = btn
			btn.text = "[ Нажмите клавишу... ]"
		)
		row.add_child(lbl)
		row.add_child(btn)
		list.add_child(row)

func build_debug_balance_ui() -> void:
	for child in balance_list.get_children():
		child.queue_free()

	var reset_btn = Button.new()
	reset_btn.text = "Сбросить баланс по умолчанию"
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
		
const LEVELS_DIR = "res://levels/"												# папка, где лежат сцены уровней (или "res://")

func build_levels_ui(list: VBoxContainer) -> void:
	var dir = DirAccess.open(LEVELS_DIR)
	if not dir:
		var err_lbl = Label.new()
		err_lbl.text = "Папка не найдена: " + LEVELS_DIR
		list.add_child(err_lbl)
		return

	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		# В веб-билде Godot добавляет суффикс .remap к .tscn, убираем его для проверки
		var clean_name = file_name.trim_suffix(".remap")
		if not dir.current_is_dir() and clean_name.ends_with(".tscn"):
			var full_path = LEVELS_DIR.path_join(clean_name)
			var btn = Button.new()
			btn.text = "Загрузить: " + clean_name.get_basename()
			btn.custom_minimum_size.y = 44
			btn.add_theme_font_size_override("font_size", 20)
			btn.pressed.connect(func():
				get_tree().paused = false										# обязательно снимаем паузу!
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED					# возвращаем захват мыши
				get_tree().change_scene_to_file(full_path)						# переходим на уровень
			)
			list.add_child(btn)
		file_name = dir.get_next()




	
