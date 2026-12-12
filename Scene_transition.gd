extends CanvasLayer

var bg: ColorRect
var title_label: Label
var bar: ProgressBar
var is_transitioning: bool = false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

	bg = ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.07, 0.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vbox)

	title_label = Label.new()
	title_label.text = "LOADING SECTOR..."
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 36)
	title_label.modulate.a = 0.0
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(title_label)

	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(360, 18)
	bar.show_percentage = false
	bar.modulate.a = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.15, 0.15)
	bar.add_theme_stylebox_override("fill", fill)
	vbox.add_child(bar)

	hide()

func change_level(scene_path: String, level_title: String = "LOADING NEXT AREA...") -> void:
	if is_transitioning or scene_path == "":
		return
	is_transitioning = true
	SaveData.mark_level_1_completed()
	Engine.time_scale = 1.0
	get_tree().paused = false
	show()
	bg.mouse_filter = Control.MOUSE_FILTER_STOP

	title_label.text = level_title
	bar.value = 0.0

	var t_in = create_tween().set_parallel(true)
	t_in.tween_property(bg, "color:a", 1.0, 0.25)
	t_in.tween_property(title_label, "modulate:a", 1.0, 0.25)
	t_in.tween_property(bar, "modulate:a", 1.0, 0.25)
	await t_in.finished

	var t_bar = create_tween()
	t_bar.tween_property(bar, "value", 100.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await t_bar.finished

	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame

	var t_out = create_tween().set_parallel(true)
	t_out.tween_property(bg, "color:a", 0.0, 0.3)
	t_out.tween_property(title_label, "modulate:a", 0.0, 0.2)
	t_out.tween_property(bar, "modulate:a", 0.0, 0.2)
	await t_out.finished

	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	is_transitioning = false
