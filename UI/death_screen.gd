extends CanvasLayer
@export_file("*.tscn") var menu_scene: String = ""

@onready var dim: ColorRect = $Dim
@onready var restart_button: Button = $Dim/Center/VBox/RestartButton
@onready var menu_button: Button = $Dim/Center/VBox/MenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	Engine.time_scale = 1.0
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	menu_button.visible = menu_scene != ""
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)

	dim.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(dim, "modulate:a", 1.0, 0.6)

	restart_button.grab_focus()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		get_viewport().set_input_as_handled()
		_on_restart_pressed()


func _on_restart_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(menu_scene)
