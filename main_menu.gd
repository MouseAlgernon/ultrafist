extends Control

const FIRST_LEVEL = "res://levels/level_1.tscn"					
const ARENA_LEVEL = "res://levels/arena.tscn"							
const SETTINGS_SCENE = preload("res://settings_menu.tscn")

var main_box: VBoxContainer
var credits_panel: PanelContainer

func _ready() -> void:
	AudioManager.play_music(false)
	Engine.time_scale = 1.0
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var canvas = CanvasLayer.new()
	add_child(canvas)


	var bg = ColorRect.new()
	bg.color = Color(0.07, 0.07, 0.09, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)


	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(center)

	main_box = VBoxContainer.new()
	main_box.add_theme_constant_override("separation", 16)
	center.add_child(main_box)

	# Название игры
	var title = Label.new()
	title.text = "UBERFIST"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(0.95, 0.2, 0.2))
	main_box.add_child(title)

	if SaveData.level_1_completed:
		add_menu_button("PLAY (arena)", func():
			get_tree().change_scene_to_file(ARENA_LEVEL)
		)
		add_menu_button("Tutorial", func():
			get_tree().change_scene_to_file(FIRST_LEVEL)
		)
	else:
		add_menu_button("Play", func():
			get_tree().change_scene_to_file(FIRST_LEVEL)
		)


	add_menu_button("Setttings", func():
		main_box.hide()
		var settings = SETTINGS_SCENE.instantiate()
		canvas.add_child(settings)
		settings.closed.connect(func(): main_box.show())
	)


	add_menu_button("Credits", func():
		main_box.hide()
		credits_panel.show()
	)

	# Кнопка Выйти
	if not OS.has_feature("web"):
		add_menu_button("QUIT", func():
			get_tree().quit()
		)

	build_credits_ui(center)

func add_menu_button(btn_text: String, callback: Callable) -> void:
	var btn = Button.new()
	btn.text = btn_text
	btn.custom_minimum_size = Vector2(320, 54)
	btn.add_theme_font_size_override("font_size", 24)
	btn.pressed.connect(callback)
	main_box.add_child(btn)

func build_credits_ui(parent_center: CenterContainer) -> void:
	credits_panel = PanelContainer.new()
	credits_panel.custom_minimum_size = Vector2(620, 400)
	credits_panel.hide()
	parent_center.add_child(credits_panel)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 15)
	credits_panel.add_child(vbox)

	var header = Label.new()
	header.text = "CREDITS"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 28)
	vbox.add_child(header)

	var text = Label.new()
	text.text = "Development, Design & Level Building: PINOK & his pure SCHIZOPHRENIA\n" + \
		"Engine: Godot Engine 4\n" + \
		"3D Models: Enemies - arcorcao, Prosthesis Arm - 1Matzh\n" + \
		"Animations: Adobe Mixamo, Prosthesis Arm - 1Matzh\n" + \
		"Music & SFX: Main Battle Music - DavidKBD, Steps & Parry - Coffeevalenbat, Menu - ChajaMakesMusic\n" + \
		"Textures & Fonts: Marble - tempisq, Others - Screaming Brain Studios\n" + \
		"Humor: Pinok"

	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	text.add_theme_font_size_override("font_size", 20)
	vbox.add_child(text)

	var close_btn = Button.new()
	close_btn.text = "Назад"
	close_btn.custom_minimum_size.y = 48
	close_btn.add_theme_font_size_override("font_size", 22)
	close_btn.pressed.connect(func():
		credits_panel.hide()
		main_box.show()
	)
	vbox.add_child(close_btn)
