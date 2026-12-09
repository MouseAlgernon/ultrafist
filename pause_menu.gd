extends Control

const SETTINGS_SCENE = preload("res://settings_menu.tscn")						# укажите точный путь к сцене настроек

@onready var main_box: VBoxContainer =$VBoxContainer
@onready var resume_btn: Button = get_node_or_null("VBoxContainer/ResumeButton")
@onready var restart_btn: Button = get_node_or_null("VBoxContainer/RestartButton")
@onready var settings_btn: Button = get_node_or_null("VBoxContainer/SettingsButton")
@onready var exit_btn: Button = get_node_or_null("VBoxContainer/ExitButton")	# проверьте имя: ExitButton или QuitButton
@onready var balance_btn: Button = get_node_or_null("VBoxContainer/BalanceButton")


func _ready() -> void:
	hide()
	if resume_btn: resume_btn.pressed.connect(toggle_pause)
	if restart_btn: restart_btn.pressed.connect(_on_restart_pressed)
	if settings_btn: settings_btn.pressed.connect(_on_settings_pressed)
	if exit_btn: exit_btn.pressed.connect(_on_quit_pressed)
	if balance_btn: balance_btn.pressed.connect(_on_settings_pressed)

func toggle_pause() -> void:
	Engine.time_scale = 1.0														# снимаем любой хитстоп при открытии/закрытии паузы!
	var is_paused = not get_tree().paused
	get_tree().paused = is_paused
	visible = is_paused
	if not is_paused:
		main_box.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_paused else Input.MOUSE_MODE_CAPTURED


func _on_restart_pressed() -> void:
	Engine.time_scale = 1.0														# сбрасываем хитстоп перед рестартом!
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()

func _on_settings_pressed() -> void:											# открыть сцену настроек поверх паузы
	main_box.hide()
	var settings = SETTINGS_SCENE.instantiate()
	add_child(settings)
	settings.closed.connect(func():
		main_box.show()
	)

func _on_quit_pressed() -> void:
	Engine.time_scale = 1.0														# сбрасываем хитстоп перед выходом в меню!
	var cfg = ConfigFile.new()
	cfg.set_value("Settings", "sensitivity", Balance.mouse_sensitivity)
	cfg.save("user://savegame.cfg")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main_menu.tscn")
