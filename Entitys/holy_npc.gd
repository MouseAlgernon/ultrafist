extends StaticBody3D

@export_group("Свет и свечение поверхности")
@export var pulse_light: bool = true
@export var base_light_energy: float = 2.5
@export var surface_glow_energy: float = 4.0

@export_group("Диалоги, голос и бесконечные сцены")
@export var npc_name: String = "THE RADIANT ONE"
@export_multiline var dialogue_lines: Array[String] = [
	"Be not afraid, machine of flesh and steel.",
	"Your path lies beyond the iron gate.",
	"Go now. Strike true."
]
# Голосовые файлы (.wav / .ogg / .mp3) для каждой реплики по порядку
@export var voice_clips: Array[AudioStream] = []
# Имена анимаций для каждой реплики (будут играть бесконечно по кругу)
@export var line_animations: Array[String] = ["sitting"]
@export var default_anim: String = "sitting "


@onready var light: OmniLight3D = get_node_or_null("HolyLight")
@onready var talk_zone: Area3D = get_node_or_null("TalkZone")
@onready var anim: AnimationPlayer = find_child("AnimationPlayer", true, false)

var voice_player: AudioStreamPlayer3D
var player_in_range: bool = false
var is_talking: bool = false
var current_line: int = 0
var time_passed: float = 0.0

# UI диалога
var ui_layer: CanvasLayer
var prompt_label: Label
var dialog_panel: PanelContainer
var name_label: Label
var text_label: Label

func _ready() -> void:
	
	if not InputMap.has_action("interact_f"):
		InputMap.add_action("interact_f")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F
		InputMap.action_add_event("interact_f", ev)

	# Создаём 3D-плеер для голоса прямо на NPC
	voice_player = AudioStreamPlayer3D.new()
	voice_player.max_distance = 18.0
	add_child(voice_player)

	if talk_zone:
		talk_zone.body_entered.connect(_on_zone_entered)
		talk_zone.body_exited.connect(_on_zone_exited)

	make_surface_glow()
	play_looped_anim(default_anim)
	setup_dialog_ui()

func make_surface_glow() -> void:
	var glow_col := Color(1.0, 0.92, 0.65)
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh_inst := node as MeshInstance3D
		if not mesh_inst or not mesh_inst.mesh:
			continue
		for surf_idx in mesh_inst.mesh.get_surface_count():
			var mat: Material = mesh_inst.get_active_material(surf_idx)
			if mat is StandardMaterial3D:
				var new_mat := mat.duplicate() as StandardMaterial3D
				new_mat.emission_enabled = true
				new_mat.emission = glow_col
				new_mat.emission_energy_multiplier = surface_glow_energy
				new_mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
				mesh_inst.set_surface_override_material(surf_idx, new_mat)


func play_looped_anim(anim_name: String) -> void:
	if not anim:
		return

	var target_anim := anim_name
	if not anim.has_animation(target_anim):
		var clean_query := anim_name.strip_edges().to_lower()
		for a in anim.get_animation_list():
			if a.strip_edges().to_lower() == clean_query:
				target_anim = a
				break

	if target_anim == "" or not anim.has_animation(target_anim):
		return

	var anim_res := anim.get_animation(target_anim)
	if anim_res:
		anim_res.loop_mode = Animation.LOOP_LINEAR
	if anim.current_animation != target_anim or not anim.is_playing():
		anim.play(target_anim, 0.25)



func setup_dialog_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 50
	add_child(ui_layer)

	prompt_label = Label.new()
	prompt_label.text = "Press [F] to speak"
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_label.offset_top = -140
	prompt_label.offset_bottom = -100
	prompt_label.add_theme_font_size_override("font_size", 26)
	prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.5))
	prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt_label.add_theme_constant_override("outline_size", 5)
	prompt_label.hide()
	ui_layer.add_child(prompt_label)

	dialog_panel = PanelContainer.new()
	dialog_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dialog_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dialog_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialog_panel.offset_left = -380
	dialog_panel.offset_right = 380
	dialog_panel.offset_top = -220
	dialog_panel.offset_bottom = -60

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.05, 0.9)
	style.border_color = Color(1.0, 0.85, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	dialog_panel.add_theme_stylebox_override("panel", style)
	dialog_panel.hide()
	ui_layer.add_child(dialog_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	dialog_panel.add_child(vbox)

	name_label = Label.new()
	name_label.text = npc_name
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	vbox.add_child(name_label)

	text_label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	text_label.custom_minimum_size = Vector2(700, 60)
	text_label.add_theme_font_size_override("font_size", 24)
	text_label.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(text_label)

	var hint := Label.new()
	hint.text = "[F] Next"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(0.8, 0.75, 0.5))
	vbox.add_child(hint)

func _process(delta: float) -> void:
	time_passed += delta
	if light and pulse_light:
		light.light_energy = base_light_energy + sin(time_passed * 2.5) * (base_light_energy * 0.2)

func _on_zone_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = true
		if not is_talking:
			prompt_label.show()

func _on_zone_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = false
		prompt_label.hide()
		if is_talking:
			end_dialogue()

func _unhandled_input(event: InputEvent) -> void:
	if not player_in_range:
		return
	if event.is_action_pressed("interact_f"):
		if not is_talking:
			start_dialogue()
		else:
			advance_dialogue()
		get_viewport().set_input_as_handled()

func start_dialogue() -> void:
	if dialogue_lines.is_empty():
		return
	is_talking = true
	current_line = 0
	prompt_label.hide()
	dialog_panel.show()
	show_current_line()

func advance_dialogue() -> void:
	current_line += 1
	if current_line >= dialogue_lines.size():
		end_dialogue()
	else:
		show_current_line()

func show_current_line() -> void:
	text_label.text = dialogue_lines[current_line]

	# Проигрываем голосовой файл для текущей реплики
	voice_player.stop()
	if current_line < voice_clips.size() and voice_clips[current_line] != null:
		voice_player.stream = voice_clips[current_line]
		voice_player.play()

	# Включаем бесконечную анимацию для этой реплики
	if current_line < line_animations.size() and line_animations[current_line] != "":
		play_looped_anim(line_animations[current_line])

func end_dialogue() -> void:
	is_talking = false
	dialog_panel.hide()
	voice_player.stop()
	if player_in_range:
		prompt_label.show()
	play_looped_anim(default_anim)
