extends Area3D

@export_file("*.tscn") var next_level_path: String = ""
@export var loading_title: String = "SECTOR 02 // OVERDRIVE"
@export var prompt_text: String = "Press [F] to continue"

var player_in_zone: bool = false
var prompt_label: Label

func _ready() -> void:
	if not InputMap.has_action("interact_f"):
		InputMap.add_action("interact_f")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F
		InputMap.action_add_event("interact_f", ev)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	setup_prompt_ui()

func setup_prompt_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	prompt_label = Label.new()
	prompt_label.text = prompt_text
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_label.offset_top = -140
	prompt_label.offset_bottom = -90
	prompt_label.add_theme_font_size_override("font_size", 26)
	prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt_label.add_theme_constant_override("outline_size", 6)
	prompt_label.hide()
	canvas.add_child(prompt_label)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		prompt_label.text = prompt_text
		player_in_zone = true
		prompt_label.show()

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_zone = false
		prompt_label.hide()

func _unhandled_input(event: InputEvent) -> void:
	if player_in_zone and event.is_action_pressed("interact_f"):
		if next_level_path == "":
			push_warning("Next Level Path is empty on LevelExit!")
			return
		prompt_label.hide()
		player_in_zone = false
		monitoring = false
		SceneTransition.change_level(next_level_path, loading_title)
