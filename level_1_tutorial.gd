extends Node3D

@export_group("Видео для этапов (опционально .ogv)")
@export_group("Видео для этапов (опционально .ogv)")
@export var video_1: VideoStream
@export var voice_1: AudioStream
@export var video_2: VideoStream
@export var voice_2: AudioStream
@export var video_3: VideoStream
@export var voice_3: AudioStream

@export_group("Узлы комнаты")
@export var projector_screen: Node3D
@export var room_lamps: Array[Light3D] = []
@export var lamp_meshes: Array[MeshInstance3D] = []
@export var dummy_spawns_3: Array[Marker3D] = []
@export var firing_squad_spawns: Array[Marker3D] = []
@export var firing_squad_zone: Area3D
@export var bullet_spawn_point: Marker3D
@export var exit_portal: Area3D
@export var exit_target_pos: Area3D

@export_group("Подсказки и оптимизация для веба")
@export var hint_font_res: Font
@export var prewarm_on_start: bool = true
@export var prewarm_entities: bool = true



const DUMMY_SCENE = preload("res://Entitys/enemy_dummy.tscn")
const BULLET_SCENE = preload("res://Entitys/enemy_bullet.tscn")
const TURRET_SCENE = preload("res://Entitys/ennemy_turret.tscn")
const KEYS_ATLAS = preload("res://keys_atlas.png")

const ICON_REGIONS = {
	"MOUSE": Rect2(0, 0, 110, 64),
	"LMB": Rect2(110, 0, 110, 64),
	"RMB": Rect2(220, 0, 110, 64),
	"W": Rect2(330, 0, 110, 64),
	"A": Rect2(440, 0, 110, 64),
	"S": Rect2(550, 0, 110, 64),
	"D": Rect2(660, 0, 110, 64),
	"SPACE": Rect2(770, 0, 110, 64),
	"SHIFT": Rect2(880, 0, 110, 64),
	"E": Rect2(990, 0, 110, 64),
	"F": Rect2(1100, 0, 110, 64),
}


const FADE_IN := 0.4
const FADE_OUT := 0.7
const GAP := 0.3
const HOLD_AFTER_ACTION := 0.8
const MIN_VISIBLE := 1.2

enum Step {
	LOOK, MOVE, JUMP, SPRINT, PUNCH, BLOCK, ULT,
	WATCH_VID_1, PLAYING_VID_1,
	KILL_FREE, KILL_WALL_SLAM,
	WATCH_VID_2, PLAYING_VID_2,
	PARRY_SINGLE,
	WATCH_VID_3, PLAYING_VID_3,
	FIRING_SQUAD_POS, FIRING_SQUAD_ACTIVE,
	DONE
}

var current_step: Step = Step.LOOK
var mouse_moved_dist: float = 0.0
var active_dummies: Array[Node3D] = []

# Экран смерти / реанимации
var death_overlay: ColorRect
var death_text_label: Label
var death_timer_label: Label
var player_start_transform: Transform3D
var is_respawning: bool = false

# UI и кэш
var hint_root: HBoxContainer
var hint_icon_box: PanelContainer
var hint_icon_row: HBoxContainer
var hint_label: Label
var hint_font: Font
var hint_tween: Tween
var hint_text_raw: String = ""
var hint_started_at: int = 0
var is_transitioning: bool = false
var countdown_label: Label
var icon_pool: Dictionary = {}

# Переменные тренировки
var parries_done: int = 0
var single_shoot_timer: float = 0.0
var logic_check_timer: float = 0.0
var default_lamp_color: Color = Color(0.7, 0.8, 1.0)
var player_in_squad_zone: bool = false
var cached_lamp_mats: Array[StandardMaterial3D] = []


func _ready() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player_start_transform = player.global_transform

	setup_ui()
	cache_lamp_materials()
	set_lamps_parry_state(false)

	if firing_squad_zone:
		firing_squad_zone.hide()
		firing_squad_zone.monitoring = false
		firing_squad_zone.body_entered.connect(_on_squad_zone_entered)
		firing_squad_zone.body_exited.connect(_on_squad_zone_exited)

	if not InputMap.has_action("interact_f"):
		InputMap.add_action("interact_f")
		var ev = InputEventKey.new()
		ev.physical_keycode = KEY_F
		InputMap.action_add_event("interact_f", ev)

	if exit_portal:
		exit_portal.hide()
		exit_portal.monitoring = false
		if "prompt_text" in exit_portal:
			exit_portal.prompt_text = "Press [F] to exit the level"

	if prewarm_on_start:
		await warm_up()

	advance_to(Step.LOOK)


func cache_lamp_materials() -> void:
	cached_lamp_mats.clear()
	for m in lamp_meshes:
		if is_instance_valid(m):
			var mat = m.get_active_material(0)
			if mat is StandardMaterial3D:
				cached_lamp_mats.append(mat)
func warm_up() -> void:
	is_transitioning = true
	var all_text := "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюяABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789/:()!.,-+ "
	show_hint(all_text, ["MOUSE", "LMB", "RMB", "W", "A", "S", "D", "SPACE", "SHIFT", "E"])
	if hint_tween:
		hint_tween.kill()
	hint_root.modulate.a = 0.01

	countdown_label.text = "0123456789"
	countdown_label.modulate.a = 0.01
	countdown_label.show()

	var temp_nodes: Array[Node] = []
	if prewarm_entities:
		var far := Vector3(0, -500, 0)
		for scene in [DUMMY_SCENE, TURRET_SCENE, BULLET_SCENE]:
			if not scene:
				continue
			var n = scene.instantiate()
			add_child(n)
			if n is Node3D:
				n.global_position = far
			if "can_shoot" in n:
				n.can_shoot = false
			if "can_move" in n:
				n.can_move = false
			temp_nodes.append(n)

	for i in 3:
		await get_tree().process_frame

	for n in temp_nodes:
		if is_instance_valid(n):
			n.queue_free()

	countdown_label.hide()
	countdown_label.modulate.a = 1.0
	countdown_label.text = ""
	hint_root.hide()
	hint_root.modulate.a = 0.0
	hint_text_raw = ""
	is_transitioning = false


func setup_ui() -> void:
	var canvas = CanvasLayer.new()
	add_child(canvas)

	if hint_font_res:
		hint_font = hint_font_res
	else:
		var fv := FontVariation.new()
		fv.base_font = ThemeDB.fallback_font
		fv.variation_embolden = 0.8
		hint_font = fv
	if hint_font is FontFile:
		hint_font.multichannel_signed_distance_field = true

	hint_root = HBoxContainer.new()
	hint_root.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	hint_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_root.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint_root.offset_top = -120
	hint_root.offset_bottom = -120
	hint_root.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_root.add_theme_constant_override("separation", 18)
	hint_root.modulate.a = 0.0
	hint_root.hide()
	canvas.add_child(hint_root)

	hint_icon_box = PanelContainer.new()
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color(0.10, 0.10, 0.10, 0.82)
	box_style.set_corner_radius_all(8)
	box_style.content_margin_left = 12
	box_style.content_margin_right = 12
	box_style.content_margin_top = 10
	box_style.content_margin_bottom = 10
	hint_icon_box.add_theme_stylebox_override("panel", box_style)
	hint_icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint_root.add_child(hint_icon_box)

	hint_icon_row = HBoxContainer.new()
	hint_icon_row.add_theme_constant_override("separation", 6)
	hint_icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_icon_box.add_child(hint_icon_row)

	hint_label = Label.new()
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_override("font", hint_font)
	hint_label.add_theme_font_size_override("font_size", 30)
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hint_label.add_theme_constant_override("outline_size", 4)
	hint_root.add_child(hint_label)

	countdown_label = Label.new()
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	countdown_label.offset_left = -200
	countdown_label.offset_right = 200
	countdown_label.offset_top = -80
	countdown_label.offset_bottom = 80
	countdown_label.add_theme_font_override("font", hint_font)
	countdown_label.add_theme_font_size_override("font_size", 84)
	countdown_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	countdown_label.add_theme_color_override("font_outline_color", Color.BLACK)
	countdown_label.add_theme_constant_override("outline_size", 6)
	countdown_label.hide()
	canvas.add_child(countdown_label)
	
		# Серый экран реанимации
	death_overlay = ColorRect.new()
	death_overlay.color = Color(0.18, 0.18, 0.20, 0.94)
	death_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_overlay.hide()
	canvas.add_child(death_overlay)

	var death_vbox := VBoxContainer.new()
	death_vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	death_vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	death_vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	death_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	death_vbox.add_theme_constant_override("separation", 24)
	death_overlay.add_child(death_vbox)

	death_text_label = Label.new()
	death_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	death_text_label.custom_minimum_size.x = 760
	death_text_label.add_theme_font_override("font", hint_font)
	death_text_label.add_theme_font_size_override("font_size", 32)
	death_text_label.add_theme_color_override("font_color", Color(0.92, 0.92, 0.92))
	death_vbox.add_child(death_text_label)

	death_timer_label = Label.new()
	death_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_timer_label.add_theme_font_override("font", hint_font)
	death_timer_label.add_theme_font_size_override("font_size", 42)
	death_timer_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	death_vbox.add_child(death_timer_label)



func get_icon_node(key_str: String) -> TextureRect:
	if icon_pool.has(key_str):
		return icon_pool[key_str]

	var tr := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = KEYS_ATLAS
	atlas.region = ICON_REGIONS.get(key_str, Rect2(0, 0, 110, 64))
	atlas.filter_clip = true

	tr.texture = atlas
	tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon_pool[key_str] = tr
	hint_icon_row.add_child(tr)
	return tr


func show_hint(txt: String, icons: Array = [], col: Color = Color.WHITE) -> void:
	if txt == hint_text_raw and hint_root.visible:
		return
	hint_text_raw = txt
	hint_started_at = Time.get_ticks_msec()

	for c in hint_icon_row.get_children():
		c.hide()

	for k in icons:
		var icon_node := get_icon_node(str(k))
		hint_icon_row.move_child(icon_node, -1)
		icon_node.show()

	hint_icon_box.visible = not icons.is_empty()
	hint_label.text = txt
	hint_label.add_theme_color_override("font_color", col)

	var already_visible: bool = hint_root.visible and hint_root.modulate.a > 0.5
	if hint_tween:
		hint_tween.kill()
	hint_root.show()
	if already_visible:
		hint_root.modulate.a = 1.0
	else:
		hint_root.modulate.a = 0.0
		hint_tween = create_tween()
		hint_tween.tween_property(hint_root, "modulate:a", 1.0, FADE_IN)


func hide_hint(duration: float = FADE_OUT) -> void:
	hint_text_raw = ""
	if hint_tween:
		hint_tween.kill()
	if duration <= 0.0:
		hint_root.modulate.a = 0.0
		hint_root.hide()
		return
	hint_tween = create_tween()
	hint_tween.tween_property(hint_root, "modulate:a", 0.0, duration)
	hint_tween.tween_callback(hint_root.hide)


func complete_step(next: Step) -> void:
	if is_transitioning:
		return
	is_transitioning = true

	var shown_for: float = (Time.get_ticks_msec() - hint_started_at) / 1000.0
	var hold: float = max(HOLD_AFTER_ACTION, MIN_VISIBLE - shown_for)
	await get_tree().create_timer(hold).timeout

	hide_hint(FADE_OUT)
	await get_tree().create_timer(FADE_OUT + GAP).timeout

	is_transitioning = false
	advance_to(next)


func _input(event: InputEvent) -> void:
	if is_transitioning:
		return
	match current_step:
		Step.LOOK:
			if event is InputEventMouseMotion:
				mouse_moved_dist += event.relative.length()
				if mouse_moved_dist > 180.0:
					complete_step(Step.MOVE)
		Step.MOVE:
			if Input.get_vector("Mv_left", "Mv_right", "Mv_forward", "Mv_backward").length() > 0.1:
				complete_step(Step.JUMP)
		Step.JUMP:
			if event.is_action_pressed("Ab_jump"):
				complete_step(Step.SPRINT)
		Step.SPRINT:
			if event.is_action_pressed("Md_run"):
				complete_step(Step.PUNCH)
		Step.PUNCH:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				complete_step(Step.BLOCK)
		Step.BLOCK:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
				complete_step(Step.ULT)
		Step.ULT:
			if event.is_action_pressed("Ab_ult"):
				complete_step(Step.WATCH_VID_1)


func _process(delta: float) -> void:
	if current_step == Step.PARRY_SINGLE and not is_transitioning:
		single_shoot_timer -= delta
		if single_shoot_timer <= 0.0:
			single_shoot_timer = 2.0
			var pos := bullet_spawn_point.global_position if bullet_spawn_point else Vector3(0, 1.5, -8)
			fire_telegraphed_bullet(pos, true)
		return

	logic_check_timer -= delta
	if logic_check_timer > 0.0:
		return
	logic_check_timer = 0.15

	if current_step in [Step.WATCH_VID_1, Step.WATCH_VID_2, Step.WATCH_VID_3] and projector_screen:
		if is_transitioning:
			return
		var player = get_tree().get_first_node_in_group("player")
		if player:
			var cam = player.get_node("Camera3D")
			var to_proj = (projector_screen.global_position - cam.global_position).normalized()
			if (-cam.global_transform.basis.z.normalized()).dot(to_proj) > 0.85:
				trigger_video_step()

	elif current_step == Step.KILL_FREE:
		if not active_dummies.is_empty() and get_alive_count() == 0:
			complete_step(Step.KILL_WALL_SLAM)

	elif current_step == Step.KILL_WALL_SLAM:
		if is_transitioning or active_dummies.is_empty():
			return
		var alive_cnt = get_alive_count()
		if alive_cnt > 0 and alive_cnt < 3:
			show_hint("You need to kill all three of them in one go by slamming them against the wall.!", ["E"], Color(1.0, 0.4, 0.4))
			spawn_dummies_at(dummy_spawns_3, int(Balance.punch_damage * 1.5))
		elif alive_cnt == 0:
			complete_step(Step.WATCH_VID_2)

	elif current_step == Step.FIRING_SQUAD_ACTIVE:
		if get_alive_count() == 0:
			advance_to(Step.DONE)
func advance_to(next_step: Step) -> void:
	current_step = next_step
	match current_step:
		Step.LOOK:
			show_hint("Look around", ["MOUSE"])
		Step.MOVE:
			show_hint("Move", ["W", "A", "S", "D"])
		Step.JUMP:
			show_hint("jump", ["SPACE"])
		Step.SPRINT:
			show_hint("Accelerate (hold)", ["SHIFT"])
		Step.PUNCH:
			show_hint("Punch", ["LMB"])
		Step.BLOCK:
			show_hint("Shield (hold)", ["RMB"])
		Step.ULT:
			show_hint("gust of wind", ["E"])
		Step.WATCH_VID_1, Step.WATCH_VID_2, Step.WATCH_VID_3:
			show_hint("Посмотрите на экран проектора")
		Step.PLAYING_VID_1, Step.PLAYING_VID_2, Step.PLAYING_VID_3:
			hide_hint(0.3)
		Step.KILL_FREE:
			show_hint("Destroy 3 mannequins using any method")
			await get_tree().process_frame
			if current_step == Step.KILL_FREE:
				spawn_dummies_at(dummy_spawns_3, Balance.punch_damage * 2)
		Step.KILL_WALL_SLAM:
			show_hint("Sweep all three of them against the wall in one swift motion.", ["E"], Color(1.0, 0.85, 0.2))
			await get_tree().process_frame
			if current_step == Step.KILL_WALL_SLAM:
				spawn_dummies_at(dummy_spawns_3, int(Balance.punch_damage * 1.5))
		Step.PARRY_SINGLE:
			parries_done = 0
			single_shoot_timer = 9999.0
			await run_countdown_3_2_1("Get ready to parry", ["RMB"])
			show_hint("Parry the projectile when the lights turn yellow. (0/3)", ["RMB"], Color(1.0, 0.9, 0.2))
			single_shoot_timer = 0.2
		Step.FIRING_SQUAD_POS:
			spawn_turrets_at(firing_squad_spawns)
			show_hint("Stand in the marked area on the floor", [], Color(1.0, 0.85, 0.2))
			if firing_squad_zone:
				firing_squad_zone.show()
				firing_squad_zone.monitoring = true
				if player_in_squad_zone:
					_start_squad_combat()
			else:
				_start_squad_combat()
		Step.DONE:
			set_lamps_parry_state(false)
			show_hint("FINE")
			lower_exit_portal()


func _on_squad_zone_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_squad_zone = true
		if current_step == Step.FIRING_SQUAD_POS:
			_start_squad_combat()


func _on_squad_zone_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_squad_zone = false


func _start_squad_combat() -> void:
	if firing_squad_zone:
		firing_squad_zone.hide()
		firing_squad_zone.set_deferred("monitoring", false)
	show_hint("Repel the turret volley upon the signal from the lights.!", ["RMB"], Color(1.0, 0.35, 0.3))
	start_firing_squad_loop()


func trigger_video_step() -> void:
	if current_step == Step.WATCH_VID_1:
		advance_to(Step.PLAYING_VID_1)
		projector_screen.play_video(video_1, voice_1)
		await projector_screen.video_finished
		advance_to(Step.KILL_FREE)

	elif current_step == Step.WATCH_VID_2:
		advance_to(Step.PLAYING_VID_2)
		projector_screen.play_video(video_2, voice_2)
		await projector_screen.video_finished
		advance_to(Step.PARRY_SINGLE)

	elif current_step == Step.WATCH_VID_3:
		advance_to(Step.PLAYING_VID_3)
		projector_screen.play_video(video_3, voice_3)
		await projector_screen.video_finished
		projector_screen.slide_open()
		await projector_screen.door_opened
		advance_to(Step.FIRING_SQUAD_POS)



func set_lamps_parry_state(is_yellow: bool) -> void:
	var target_col = Color(1.0, 0.85, 0.0) if is_yellow else default_lamp_color
	var energy = 3.5 if is_yellow else 1.0
	for lamp in room_lamps:
		if is_instance_valid(lamp):
			lamp.light_color = target_col
			lamp.light_energy = energy
	for mat in cached_lamp_mats:
		mat.albedo_color = target_col
		mat.emission = target_col


func fire_telegraphed_bullet(from_pos: Vector3, is_demo: bool, shooter_node: Node3D = null) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return
	var bullet = BULLET_SCENE.instantiate()
	add_child(bullet)
	bullet.global_position = from_pos
	bullet.shooter = shooter_node

	var spd = 20.0 if is_demo else Balance.turret_bullet_speed
	var dmg = 0 if is_demo else Balance.turret_bullet_damage
	var press = 1.5 if is_demo else Balance.turret_bullet_pressure
	var tail = Color(1.0, 0.85, 0.1) if is_demo else Balance.turret_tail_color

	bullet.setup_bullet(spd, dmg, press, Color.WHITE, tail)
	var aim = player.global_position + Vector3.UP * 1.55
	bullet.direction = (aim - from_pos).normalized()


	var dist = from_pos.distance_to(aim)
	var fly_time = dist / spd
	var warn_delay = max(0.05, fly_time - 0.22)

	get_tree().create_timer(warn_delay).timeout.connect(func():
		if is_instance_valid(bullet) and bullet.state == bullet.State.FLYING:
			set_lamps_parry_state(true)
			get_tree().create_timer(0.3).timeout.connect(func(): set_lamps_parry_state(false))
	)

	if is_demo:
		bullet.tree_exiting.connect(func():
			if current_step == Step.PARRY_SINGLE and bullet.state == bullet.State.PARRIED:
				parries_done += 1
				if parries_done >= 3:
					complete_step(Step.WATCH_VID_3)
				else:
					show_hint("Отбито: " + str(parries_done) + "/3 — ждите жёлтый свет ламп", ["RMB"], Color(1.0, 0.9, 0.2))
		)


func spawn_turrets_at(markers: Array[Marker3D]) -> void:
	clear_all_dummies()
	for m in markers:
		if not m or not TURRET_SCENE:
			continue
		var t = TURRET_SCENE.instantiate()
		add_child(t)
		t.global_position = m.global_position
		t.rotation = m.rotation
		t.can_move = false
		t.can_shoot = false
		active_dummies.append(t)


func start_firing_squad_loop() -> void:
	current_step = Step.FIRING_SQUAD_ACTIVE
	while current_step == Step.FIRING_SQUAD_ACTIVE and get_alive_count() > 0:
		await get_tree().create_timer(2.0).timeout
		if current_step != Step.FIRING_SQUAD_ACTIVE:
			break
		for turret in active_dummies:
			if is_instance_valid(turret) and not turret.is_dead:
				var spawn_pos = turret.global_position + Vector3.UP * 1.2 - turret.global_transform.basis.z * 0.8
				fire_telegraphed_bullet(spawn_pos, false, turret)


func run_countdown_3_2_1(title: String, icons: Array = []) -> void:
	show_hint(title, icons, Color(1.0, 0.9, 0.2))
	countdown_label.show()
	for num in ["3", "2", "1"]:
		countdown_label.text = num
		await get_tree().create_timer(0.8).timeout
	countdown_label.hide()


func spawn_dummies_at(markers: Array[Marker3D], target_hp: int) -> void:
	clear_all_dummies()
	for m in markers:
		if not m:
			continue
		var d = DUMMY_SCENE.instantiate()
		add_child(d)
		d.global_position = m.global_position
		d.rotation = m.rotation
		d.hp = target_hp
		active_dummies.append(d)


func clear_all_dummies() -> void:
	for d in active_dummies:
		if is_instance_valid(d):
			d.queue_free()
	active_dummies.clear()


func get_alive_count() -> int:
	var count := 0
	for d in active_dummies:
		if is_instance_valid(d) and not d.is_dead:
			count += 1
	return count


func lower_exit_portal() -> void:
	if not exit_portal:
		return
	exit_portal.show()
	exit_portal.monitoring = true
	if exit_target_pos:
		var t = create_tween()
		t.tween_property(exit_portal, "global_position", exit_target_pos.global_position, 1.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		
		
func can_intercept_death() -> bool:
	return current_step in [Step.FIRING_SQUAD_POS, Step.FIRING_SQUAD_ACTIVE]

func on_player_died() -> void:
	if is_respawning:
		return

	is_respawning = true
	is_transitioning = true

	var resume_step := current_step
	if current_step in [Step.PLAYING_VID_3, Step.FIRING_SQUAD_POS, Step.FIRING_SQUAD_ACTIVE]:
		resume_step = Step.FIRING_SQUAD_POS
		clear_all_dummies()

	set_lamps_parry_state(false)
	if firing_squad_zone:
		firing_squad_zone.hide()
		firing_squad_zone.set_deferred("monitoring", false)
	for child in get_children():
		if child.is_in_group("bullet") or child.scene_file_path == BULLET_SCENE.resource_path:
			child.queue_free()

	hide_hint(0.1)
	death_text_label.text = "If you had a more expensive prosthesis — no way in hell we'd resuscitate you"
	death_overlay.show()

	for sec in range(5, 0, -1):
		death_timer_label.text = "Resuscitating in: " + str(sec) + "..."
		await get_tree().create_timer(1.0).timeout

	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.global_transform = player_start_transform
		if player.has_method("revive"):
			player.revive()
		else:
			player.hp = Balance.player_max_hp if Balance.player_max_hp > 0 else 100

	death_overlay.hide()
	is_transitioning = false
	is_respawning = false

	advance_to(resume_step)
