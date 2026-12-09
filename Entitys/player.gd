extends CharacterBody3D

const WIND_SCENE = preload("res://Entitys/wind_gust.tscn")

# УЗЛЫ
@onready var anim: AnimationPlayer = $Camera3D/Sketchfab_Scene/AnimationPlayer
@onready var attack_area: Area3D = get_node_or_null("Camera3D/AttackArea")
@onready var shield_area: Area3D = get_node_or_null("Camera3D/ShieldArea")
@onready var shield_shape: CollisionShape3D = get_node_or_null("Camera3D/ShieldArea/CollisionShape3D")
@onready var pause_menu: Control = get_node_or_null("CanvasLayer/PauseMenu")

# СОСТОЯНИЯ БОЯ И ДВИЖЕНИЯ
var punch_right = true
var is_punching = false
var is_blocking = false
var is_ulting = false
var punch_timer = 0.0
var was_on_floor = true
var shake_strength: float = 0.0
var shake_decay: float = 2.5

# СОСТОЯНИЯ ЩИТА И ЗДОРОВЬЯ
var hp: int = 100
var shield_pressure: float = 0.0
var parry_timer: float = 0.0
var shield_broken: bool = false
var caught_bullets: Array = []


# УЗЛЫ ИНТЕРФЕЙСА
var hp_bar: ProgressBar
var trail_bar: ProgressBar
var shield_bar: ProgressBar
var hp_label: Label
var flash_rect: ColorRect

func _ready() -> void:
	add_to_group("player")
	Engine.time_scale = 1.0														# гарантия, что время не застрянет после рестарта!
	hp = Balance.player_max_hp
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	anim.animation_finished.connect(_on_animation_finished)
	anim.play("rig|Idle")
	if shield_shape:
		shield_shape.disabled = true
	if pause_menu:
		pause_menu.hide()
	setup_ultrakill_hud()

func _input(event: InputEvent) -> void:											# пауза по Tab (вместо Esc)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		if pause_menu and pause_menu.has_method("toggle_pause"):
			pause_menu.toggle_pause()
			get_viewport().set_input_as_handled()	

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation_degrees.y -= event.relative.x * Balance.mouse_sensitivity
		$Camera3D.rotation_degrees.x -= event.relative.y * Balance.mouse_sensitivity / 1.4
		$Camera3D.rotation_degrees.x = clamp($Camera3D.rotation_degrees.x, -90.0, 80.0)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func use_ult() -> void:
	if is_ulting:
		return
	is_ulting = true
	is_punching = false
	if is_blocking:
		stop_block()
	anim.play("rig|Equip", 0.0, -4.0, true)

func start_block() -> void:
	if shield_broken:
		return
	is_blocking = true
	is_punching = false
	parry_timer = Balance.parry_window
	anim.play("rig|Block_Start", 0.0, 8.0)
	anim.seek(0.08, true)
	add_camera_shake(Balance.shake_block)										# легкая тряска при поднятии блока
	if shield_shape:
		shield_shape.disabled = false

func stop_block() -> void:
	is_blocking = false
	if shield_shape:
		shield_shape.disabled = true
	anim.play("rig|Block_Stop", 0.0, 5.0)
	release_caught_bullets()

func play_punch() -> void:														# серия ударов с фиксацией на пике выпада
	is_punching = true
	punch_timer = Balance.punch_delay
	
	var anim_name = "rig|Punch_R" if punch_right else "rig|Punch_L"
	anim.play(anim_name, 0.0, Balance.punch_anim_speed)
	anim.seek(0.12, true)
	
	punch_right = not punch_right
	
	# Ждем 0.05 сек, пока кулак долетит до максимальной амплитуды, и проверяем попадание
	await get_tree().create_timer(0.05).timeout
	if is_punching and not is_blocking and not is_ulting:
		check_hit()

func check_hit() -> void:														# удар на пике амплитуды
	if not attack_area:
		return
	var hit_anyone = false
	for body in attack_area.get_overlapping_bodies():
		if body != self and body.has_method("take_damage"):
			body.take_damage(Balance.punch_damage)
			hit_anyone = true
			
	if hit_anyone:
		add_camera_shake(Balance.shake_punch_hit)
		trigger_hitstop(Balance.hitstop_duration)	

func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == "rig|Punch_R" or anim_name == "rig|Punch_L":
		is_punching = false
	elif anim_name == "rig|Block_Start" and is_blocking:
		anim.play("rig|Block", 0.05)
	elif anim_name == "rig|Equip" and is_ulting:
		anim.play("rig|Take_Stop", 0.0, 1.0)
		anim.seek(0.5, true)
		anim.speed_scale = -1.5
		spawn_wind_gust()
		await get_tree().create_timer(0.5 / 1.5).timeout
		anim.speed_scale = 1.0
		is_ulting = false

func _physics_process(delta: float) -> void:
	# Используем фиксированный шаг 0.016, чтобы тряска жила даже при Engine.time_scale = 0.0!
	if shake_strength > 0.0:
		shake_strength = move_toward(shake_strength, 0.0, shake_decay * 0.016)
		$Camera3D.h_offset = randf_range(-shake_strength, shake_strength)
		$Camera3D.v_offset = randf_range(-shake_strength, shake_strength)
	else:
		$Camera3D.h_offset = 0.0
		$Camera3D.v_offset = 0.0
	if punch_timer > 0.0:
		punch_timer -= delta
	if parry_timer > 0.0:
		parry_timer -= delta

	if not is_blocking and shield_pressure > 0.0:
		shield_pressure = move_toward(shield_pressure, 0.0, Balance.shield_recovery_rate * delta)
		if shield_pressure <= 0.0:
			shield_broken = false
	if shield_bar:
		shield_bar.max_value = Balance.shield_max_pressure
		shield_bar.value = Balance.shield_max_pressure - shield_pressure

	if Input.is_action_just_pressed("Ab_ult") and not is_ulting:
		use_ult()

	if not is_ulting:
		var rmb = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if rmb and not is_blocking and not shield_broken:
			start_block()
		elif not rmb and is_blocking:
			stop_block()

		if not is_blocking and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if punch_timer <= 0.0:
				play_punch()

	var inputDirection2D = Input.get_vector("Mv_left", "Mv_right", "Mv_forward", "Mv_backward")
	var inputDirection3D = Vector3(inputDirection2D.x, 0.0, inputDirection2D.y)
	var direction = (transform.basis * inputDirection3D).normalized()
	
	var is_sprinting = Input.is_action_pressed("Md_run") and direction != Vector3.ZERO
	var current_speed = Balance.player_sprint_speed if is_sprinting else Balance.player_walk_speed

	velocity.x = direction.x * current_speed
	velocity.z = direction.z * current_speed

	velocity.y -= Balance.player_gravity * delta
	if Input.is_action_just_pressed("Ab_jump") and is_on_floor():
		velocity.y = Balance.player_jump_force
	elif Input.is_action_just_released("Ab_jump") and velocity.y > 0:
		velocity.y = -1
	
	move_and_slide()
	
	var on_floor = is_on_floor()
	if not is_punching and not is_blocking and not is_ulting:
		if anim.current_animation == "rig|Block_Stop" and anim.is_playing():
			pass
		elif not on_floor:
			if was_on_floor:
				anim.play("rig|Unequip", 0.05, 2.5)
		else:
			if not was_on_floor:
				anim.play("rig|Equip", 0.05, 2.5)
			elif anim.current_animation != "rig|Equip" or not anim.is_playing():
				if is_sprinting and anim.current_animation != "rig|Sprint_Type_2":
					anim.play("rig|Sprint_Type_2", 0.12)
				elif not is_sprinting and anim.current_animation != "rig|Idle":
					anim.play("rig|Idle", 0.15)
						
	was_on_floor = on_floor

func spawn_wind_gust() -> void:
	var gust = WIND_SCENE.instantiate()
	get_tree().current_scene.add_child(gust)
	gust.global_transform = $Camera3D.global_transform
	gust.position -= $Camera3D.global_transform.basis.z * 1.2

# --- ЛОГИКА ЩИТА ---
func on_shield_hit_bullet(bullet: Node3D, shield: Area3D) -> void:
	if parry_timer > 0.0:
		bullet.parry(-$Camera3D.global_transform.basis.z.normalized())
		update_hud(Color(1.0, 0.9, 0.2, 0.25))
		add_camera_shake(Balance.shake_punch_hit * 1.3)							# мощная тряска при идеальном парировании
		trigger_hitstop(Balance.hitstop_duration * 1.5)							# чуть более долгий хитстоп при парировании
		return

	add_camera_shake(Balance.shake_block)										# тряска от попадания пули в щит
	shield_pressure += bullet.pressure_cost
	if shield_pressure > Balance.shield_max_pressure:
		shield_broken = true
		add_camera_shake(Balance.shake_damage)									# сильная тряска при пробитии щита!
		bullet.release_from_shield()
		stop_block()
	else:
		caught_bullets.append(bullet)
		bullet.catch_on_shield(shield)

func release_caught_bullets() -> void:
	for b in caught_bullets:
		if is_instance_valid(b):
			b.release_from_shield()
	caught_bullets.clear()

# --- ЗДОРОВЬЕ И HUD В СТИЛЕ ULTRAKILL ---
func setup_ultrakill_hud() -> void:
	var canvas = get_node_or_null("CanvasLayer")
	if not canvas:
		canvas = CanvasLayer.new()
		add_child(canvas)

	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(1, 0, 0, 0)
	canvas.add_child(flash_rect)

	var panel = Panel.new()
	panel.position = Vector2(30, get_viewport().get_visible_rect().size.y - 125)
	panel.size = Vector2(340, 95)
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.05, 0.05, 0.75)
	bg.border_width_left = 4
	bg.border_color = Color(0.9, 0.1, 0.1, 1.0)
	panel.add_theme_stylebox_override("panel", bg)
	canvas.add_child(panel)

	trail_bar = ProgressBar.new()
	trail_bar.position = Vector2(15, 45)
	trail_bar.size = Vector2(310, 22)
	trail_bar.max_value = Balance.player_max_hp
	trail_bar.value = hp
	trail_bar.show_percentage = false
	var trail_style = StyleBoxFlat.new()
	trail_style.bg_color = Color(1.0, 0.85, 0.2, 0.9)
	trail_bar.add_theme_stylebox_override("fill", trail_style)
	panel.add_child(trail_bar)

	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(15, 45)
	hp_bar.size = Vector2(310, 22)
	hp_bar.max_value = Balance.player_max_hp
	hp_bar.value = hp
	hp_bar.show_percentage = false
	var empty_style = StyleBoxFlat.new()
	empty_style.bg_color = Color(0, 0, 0, 0)
	var fill_style = StyleBoxFlat.new()
	fill_style.bg_color = Color(0.95, 0.12, 0.12, 1.0)
	hp_bar.add_theme_stylebox_override("background", empty_style)
	hp_bar.add_theme_stylebox_override("fill", fill_style)
	panel.add_child(hp_bar)

	shield_bar = ProgressBar.new()
	shield_bar.position = Vector2(15, 73)
	shield_bar.size = Vector2(310, 10)
	shield_bar.max_value = Balance.shield_max_pressure
	shield_bar.value = Balance.shield_max_pressure
	shield_bar.show_percentage = false
	var sh_style = StyleBoxFlat.new()
	sh_style.bg_color = Color(0.2, 0.8, 1.0, 1.0)
	shield_bar.add_theme_stylebox_override("fill", sh_style)
	panel.add_child(shield_bar)

	hp_label = Label.new()
	hp_label.position = Vector2(15, 4)
	hp_label.text = "+ " + str(hp)
	hp_label.add_theme_font_size_override("font_size", 32)
	panel.add_child(hp_label)
	

func take_damage(amount: int) -> void:
	if is_blocking:
		amount = int(amount * Balance.block_melee_mult)
		add_camera_shake(Balance.shake_block)
	else:
		add_camera_shake(Balance.shake_damage)									# сильная тряска при получении урона
	hp = clamp(hp - amount, 0, Balance.player_max_hp)
	update_hud(Color(1.0, 0.0, 0.0, 0.35))
	if hp <= 0:
		var level := get_tree().current_scene
		if level and level.has_method("on_player_died"):
			level.on_player_died()
			return
		get_tree().reload_current_scene()



func heal(amount: int) -> void:
	if hp >= Balance.player_max_hp:
		return
	hp = clamp(hp + amount, 0, Balance.player_max_hp)
	update_hud(Color(0.2, 1.0, 0.3, 0.2))

func update_hud(flash_col: Color) -> void:
	if hp_label:
		hp_label.text = "+ " + str(hp)
	if hp_bar:
		hp_bar.max_value = Balance.player_max_hp
		hp_bar.value = hp
	if trail_bar:
		trail_bar.max_value = Balance.player_max_hp
		var tween = create_tween()
		tween.tween_property(trail_bar, "value", float(hp), 0.45)
	if flash_rect:
		flash_rect.color = flash_col
		var f_tween = create_tween()
		f_tween.tween_property(flash_rect, "color:a", 0.0, 0.25)
		
func add_camera_shake(amount: float) -> void:									# запуск тряски
	shake_strength = max(shake_strength, amount)

func trigger_hitstop(duration: float) -> void:
	if Engine.time_scale == 0.0:
		return
		
	Engine.time_scale = 0.0
	if anim and is_punching:
		anim.pause()
		
	await get_tree().create_timer(duration, true, false, true).timeout
	
	# Если игрок еще на сцене — всегда возвращаем нормальный ход времени
	if is_inside_tree():
		Engine.time_scale = 1.0
		if anim and is_punching:
			anim.play()
func revive() -> void:
	hp = Balance.player_max_hp if Balance.player_max_hp > 0 else 100
	velocity = Vector3.ZERO
	shield_pressure = 0.0
	shield_broken = false
	if hp_bar:
		hp_bar.value = hp
	if hp_label:
		hp_label.text = str(hp)
	if has_method("update_hud"):
		update_hud(Color(0.2, 1.0, 0.4, 0.2))
