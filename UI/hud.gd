extends CanvasLayer

@export_group("Иконки протезов в HUD")
@export var icon_wind_blast: Texture2D
@export var icon_sky_thruster: Texture2D

@onready var hud_vp: Node = find_child("HudViewport", true, false)
@onready var flash_rect: ColorRect = find_child("FlashRect", true, false)
@onready var trail_bar: ProgressBar = find_child("TrailBar", true, false)
@onready var hp_bar: ProgressBar = find_child("HpBar", true, false)
@onready var shield_bar: ProgressBar = find_child("ShieldBar", true, false)
@onready var hp_label: Label = find_child("HpLabel", true, false)
@onready var mirror_panel: PanelContainer = find_child("MirrorPanel", true, false)
@onready var mirror_cam: Camera3D = find_child("MirrorCam", true, false)

var _trail_tween: Tween
var _flash_tween: Tween

# --- УЗЛЫ ИНТЕРФЕЙСА АРЕНЫ ---
var arena_panel: Panel
var enemies_bar: ProgressBar
var enemies_label: Label
var markers_container: Control
var warning_label: Label
var warning_shake_time: float = 0.0

# --- УЗЛЫ ИНДИКАТОРА УЛЬТЫ (СПРАВА ВНИЗУ) ---
var ult_panel: Panel
var ult_icon_rect: TextureRect
var ult_fallback_lbl: Label
var ult_cd_overlay: ColorRect
var ult_cd_label: Label

func _ready() -> void:
	_setup_arena_ui()
	_setup_ult_ui()

func _add_to_hud(node: Node) -> void:
	if is_instance_valid(hud_vp):
		hud_vp.add_child(node)
	else:
		add_child(node)

func _setup_arena_ui() -> void:
	arena_panel = Panel.new()
	arena_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	arena_panel.offset_left = -280
	arena_panel.offset_right = 280
	arena_panel.offset_top = 20
	arena_panel.offset_bottom = 68
	arena_panel.hide()
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.05, 0.05, 0.85)
	bg.border_width_bottom = 3
	bg.border_color = Color(0.95, 0.25, 0.1)
	arena_panel.add_theme_stylebox_override("panel", bg)
	_add_to_hud(arena_panel)

	enemies_bar = ProgressBar.new()
	enemies_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	enemies_bar.offset_left = 6
	enemies_bar.offset_right = -6
	enemies_bar.offset_top = 6
	enemies_bar.offset_bottom = -6
	enemies_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.15, 0.05, 0.05, 0.9)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.9, 0.15, 0.1, 1.0)
	enemies_bar.add_theme_stylebox_override("background", bar_bg)
	enemies_bar.add_theme_stylebox_override("fill", bar_fill)
	arena_panel.add_child(enemies_bar)

	enemies_label = Label.new()
	enemies_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	enemies_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemies_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	enemies_label.add_theme_font_size_override("font_size", 24)
	enemies_label.add_theme_color_override("font_outline_color", Color.BLACK)
	enemies_label.add_theme_constant_override("outline_size", 5)
	arena_panel.add_child(enemies_label)

	markers_container = Control.new()
	markers_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	markers_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena_panel.add_child(markers_container)

	warning_label = Label.new()
	warning_label.set_anchors_preset(Control.PRESET_CENTER)
	warning_label.offset_left = -450
	warning_label.offset_right = 450
	warning_label.offset_top = -120
	warning_label.offset_bottom = 120
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	warning_label.add_theme_font_size_override("font_size", 68)
	warning_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.05))
	warning_label.add_theme_color_override("font_outline_color", Color.BLACK)
	warning_label.add_theme_constant_override("outline_size", 10)
	warning_label.hide()
	_add_to_hud(warning_label)

func _setup_ult_ui() -> void:
	ult_panel = Panel.new()
	ult_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ult_panel.offset_left = -150.0
	ult_panel.offset_right = -30.0
	ult_panel.offset_top = -150.0
	ult_panel.offset_bottom = -30.0

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.08, 0.12, 0.88)
	bg.border_width_left = 4
	bg.border_width_right = 4
	bg.border_width_top = 4
	bg.border_width_bottom = 4
	bg.border_color = Color(0.2, 0.85, 1.0, 1.0)
	bg.corner_radius_top_left = 10
	bg.corner_radius_top_right = 10
	bg.corner_radius_bottom_left = 10
	bg.corner_radius_bottom_right = 10
	ult_panel.add_theme_stylebox_override("panel", bg)
	_add_to_hud(ult_panel)

	ult_icon_rect = TextureRect.new()
	ult_icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	ult_icon_rect.offset_left = 14
	ult_icon_rect.offset_right = -14
	ult_icon_rect.offset_top = 14
	ult_icon_rect.offset_bottom = -14
	ult_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ult_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ult_panel.add_child(ult_icon_rect)

	ult_fallback_lbl = Label.new()
	ult_fallback_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ult_fallback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ult_fallback_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ult_fallback_lbl.add_theme_font_size_override("font_size", 46)
	ult_panel.add_child(ult_fallback_lbl)

	ult_cd_overlay = ColorRect.new()
	ult_cd_overlay.color = Color(0.0, 0.0, 0.0, 0.72)
	ult_cd_overlay.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ult_cd_overlay.offset_top = 0.0
	ult_cd_overlay.offset_bottom = 0.0
	ult_cd_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ult_panel.add_child(ult_cd_overlay)

	ult_cd_label = Label.new()
	ult_cd_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	ult_cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ult_cd_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ult_cd_label.add_theme_font_size_override("font_size", 34)
	ult_cd_label.add_theme_color_override("font_outline_color", Color.BLACK)
	ult_cd_label.add_theme_constant_override("outline_size", 6)
	ult_panel.add_child(ult_cd_label)

func _process(delta: float) -> void:
	if is_instance_valid(warning_label) and warning_label.visible and warning_shake_time > 0.0:
		warning_shake_time -= delta
		warning_label.position += Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))

func update_ult_cooldown(cd_left: float, max_cd: float, ult_mode: int) -> void:
	if not is_instance_valid(ult_panel):
		return

	var tex := icon_sky_thruster if ult_mode == 1 else icon_wind_blast
	var accent := Color(1.0, 0.65, 0.15) if ult_mode == 1 else Color(0.2, 0.85, 1.0)

	if tex:
		ult_icon_rect.show()
		ult_icon_rect.texture = tex
		ult_icon_rect.modulate = accent if cd_left <= 0.0 else Color(0.45, 0.45, 0.45)
		ult_fallback_lbl.hide()
	else:
		ult_icon_rect.hide()
		ult_fallback_lbl.show()
		ult_fallback_lbl.text = "🚀" if ult_mode == 1 else "💨"
		ult_fallback_lbl.modulate = accent if cd_left <= 0.0 else Color(0.45, 0.45, 0.45)

	var style := ult_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style:
		style.border_color = accent if cd_left <= 0.0 else Color(0.3, 0.35, 0.4)

	if cd_left > 0.0:
		var ratio := clampf(cd_left / maxf(max_cd, 0.01), 0.0, 1.0)
		ult_cd_overlay.show()
		ult_cd_overlay.offset_top = -120.0 * ratio
		ult_cd_label.show()
		ult_cd_label.text = "%.1f" % cd_left
	else:
		ult_cd_overlay.hide()
		ult_cd_label.hide()

func update_arena_wave(wave: int, alive: int, total: int, alive_nodes: Array, player_cam: Camera3D) -> void:
	if not is_instance_valid(arena_panel):
		return
	arena_panel.show()

	if wave >= 11:
		enemies_bar.max_value = 100.0
		enemies_bar.value = 100.0
		enemies_label.text = "wave %d / 10  | ELIMINATED: %d" % [wave, SaveData.arena_kills]
	else:
		enemies_bar.max_value = maxf(float(total), 1.0)
		enemies_bar.value = float(alive)
		enemies_label.text = "wave %d / 10  |  KILLED: %d / %d" % [wave, alive, total]

	for c in markers_container.get_children():
		c.queue_free()

	if alive > 0 and alive < 3 and is_instance_valid(player_cam):
		var bar_w: float = arena_panel.size.x
		var cam_pos := player_cam.global_position
		var cam_forward := -player_cam.global_transform.basis.z
		cam_forward.y = 0.0
		cam_forward = cam_forward.normalized()
		var cam_right := player_cam.global_transform.basis.x
		cam_right.y = 0.0
		cam_right = cam_right.normalized()

		for enemy in alive_nodes:
			if not is_instance_valid(enemy):
				continue
			var to_enemy: Vector3 = enemy.global_position - cam_pos
			to_enemy.y = 0.0
			if to_enemy.length_squared() < 0.01:
				continue
			to_enemy = to_enemy.normalized()

			var dot_r := clampf(to_enemy.dot(cam_right), -1.0, 1.0)
			var dot_f := to_enemy.dot(cam_forward)
			if dot_f < 0.0:
				dot_r = -1.0 if dot_r < 0.0 else 1.0

			var marker := ColorRect.new()
			marker.size = Vector2(14, 14)
			marker.color = Color(1.0, 0.9, 0.1)
			marker.rotation_degrees = 45.0
			var x_pos := ((dot_r + 1.0) * 0.5) * (bar_w - 24.0) + 12.0
			marker.position = Vector2(x_pos, arena_panel.size.y - 6.0)
			markers_container.add_child(marker)

func show_lava_countdown(seconds_left: int) -> void:
	if not is_instance_valid(warning_label):
		return
	warning_label.show()
	warning_label.set_anchors_preset(Control.PRESET_CENTER)
	warning_label.text = "Lava is approaching!\nRun to the terminal!: %d" % seconds_left
	warning_shake_time = 0.95

func hide_lava_countdown() -> void:
	if is_instance_valid(warning_label):
		warning_label.hide()

func setup(hp: int, max_hp: int, max_shield: float) -> void:
	hp_bar.max_value = max_hp
	trail_bar.max_value = max_hp
	hp_bar.value = hp
	trail_bar.value = hp
	hp_label.text = "+ " + str(hp)
	shield_bar.max_value = max_shield
	shield_bar.value = max_shield

func update_health(hp: int, max_hp: int, flash_col: Color) -> void:
	hp_label.text = "+ " + str(hp)
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	trail_bar.max_value = max_hp

	if _trail_tween:
		_trail_tween.kill()
	_trail_tween = create_tween()
	_trail_tween.tween_property(trail_bar, "value", float(hp), 0.45)

	flash(flash_col)

func update_shield(pressure: float, max_pressure: float) -> void:
	shield_bar.max_value = max_pressure
	shield_bar.value = max_pressure - pressure

func flash(col: Color) -> void:
	flash_rect.color = col
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(flash_rect, "color:a", 0.0, 0.25)

func set_mirror_enabled(enabled: bool) -> void:
	if is_instance_valid(mirror_panel):
		mirror_panel.visible = enabled

func is_mirror_active() -> bool:
	return is_instance_valid(mirror_panel) and mirror_panel.visible

func update_mirror(pos: Vector3, yaw: float) -> void:
	if is_instance_valid(mirror_cam):
		mirror_cam.global_position = pos
		mirror_cam.global_rotation = Vector3(0.0, yaw + PI, 0.0)
