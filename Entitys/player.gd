extends CharacterBody3D

const WIND_SCENE = preload("res://Entitys/wind_gust.tscn")
const HUD_SCENE = preload("res://UI/hud.tscn")
const DEATH_SCENE = preload("res://UI/death_screen.tscn")
var is_dead: bool = false



@onready var ps1_filter_mesh: MeshInstance3D = $Camera3D.find_child("MeshInstance3D", true, false)
@onready var anim: AnimationPlayer = $Camera3D/Sketchfab_Scene/AnimationPlayer
@onready var attack_area: Area3D = get_node_or_null("Camera3D/AttackArea")
@onready var shield_area: Area3D = get_node_or_null("Camera3D/ShieldArea")
@onready var shield_shape: CollisionShape3D = get_node_or_null("Camera3D/ShieldArea/CollisionShape3D")
@onready var pause_menu: Control = get_node_or_null("CanvasLayer/PauseMenu")


const ULT_COOLDOWN: float = 4.0
var ult_cd_timer: float = 0.0

var step_sound_timer: float = 0.0

var punch_roll_offset: float = 0.0
var punch_yaw_offset: float = 0.0
var punch_right = true
var is_punching = false
var is_blocking = false
var is_ulting = false
var punch_timer = 0.0
var was_on_floor = true
var shake_strength: float = 0.0
var shake_decay: float = 2.5
var is_sliding: bool = false
var slide_velocity: Vector3 = Vector3.ZERO
var is_slamming: bool = false
var slam_direction: Vector3 = Vector3.DOWN
var default_cam_y: float = 0.0
var bob_timer: float = 0.0
var coyote_timer: float = 0.0
var trauma_timer: float = 0.0

var hp: int = 100
var shield_pressure: float = 0.0
var parry_timer: float = 0.0
var shield_broken: bool = false
var caught_bullets: Array = []

var hud: CanvasLayer
var parry_indicator: MeshInstance3D

func _ready() -> void:
	AudioManager.play_music(true)
	default_cam_y = $Camera3D.position.y
	add_to_group("player")
	Engine.time_scale = 1.0
	hp = get_effective_max_hp()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	anim.animation_finished.connect(_on_animation_finished)
	anim.play("rig|Idle")
	if shield_shape:
		shield_shape.disabled = true
	if pause_menu:
		pause_menu.hide()

	hud = HUD_SCENE.instantiate()
	add_child(hud)
	hud.setup(hp, get_effective_max_hp(), Balance.shield_max_pressure)

	apply_user_settings()
	apply_coin_upgrades()

func get_effective_max_hp() -> int:
	if SaveData.curse_glass_cannon:
		return 40
	return Balance.player_max_hp + SaveData.arena_bonus_max_hp

func apply_user_settings() -> void:
	if is_instance_valid(ps1_filter_mesh):
		ps1_filter_mesh.visible = SaveData.ps1_filter_enabled
	if not SaveData.screen_shake_enabled:
		shake_strength = 0.0
		$Camera3D.h_offset = 0.0
		$Camera3D.v_offset = 0.0

func _input(event: InputEvent) -> void:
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
	if is_ulting or ult_cd_timer > 0.0:
		return
	is_ulting = true
	is_punching = false
	ult_cd_timer = ULT_COOLDOWN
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
	add_camera_shake(Balance.shake_block)
	if shield_shape:
		shield_shape.disabled = false

func stop_block() -> void:
	is_blocking = false
	if shield_shape:
		shield_shape.disabled = true
	anim.play("rig|Block_Stop", 0.0, 5.0)
	release_caught_bullets()

func play_punch() -> void:
	AudioManager.play("swing", 0.15)
	is_punching = true
	var atk_mult: float = 1.0 + SaveData.lvl_atk_speed * 0.15 + SaveData.arena_bonus_atk_spd
	punch_timer = Balance.punch_delay / atk_mult

	var dir_sign: float = 1.0 if punch_right else -1.0
	punch_roll_offset = 4.5 * dir_sign
	punch_yaw_offset = 1.8 * dir_sign

	var anim_name = "rig|Punch_R" if punch_right else "rig|Punch_L"
	anim.play(anim_name, 0.0, Balance.punch_anim_speed * atk_mult)
	anim.seek(0.12, true)

	punch_right = not punch_right

	await get_tree().create_timer(0.05 / atk_mult).timeout
	if is_punching and not is_blocking and not is_ulting:
		check_hit()

func handle_step_up(direction: Vector3) -> void:
	if direction == Vector3.ZERO or is_slamming or velocity.y > 1.0:
		return

	var step_dir := direction.normalized()
	var max_step_height: float = 1.05
	var step_forward: float = 0.25

	if not test_move(global_transform, step_dir * step_forward):
		return

	var up_transform := global_transform
	up_transform.origin.y += max_step_height
	if test_move(up_transform, step_dir * step_forward):
		return

	var forward_transform := up_transform
	forward_transform.origin += step_dir * step_forward
	var collision := KinematicCollision3D.new()
	if test_move(forward_transform, Vector3.DOWN * max_step_height, collision):
		var step_h: float = max_step_height - collision.get_travel().length()
		if step_h > 0.02 and step_h <= max_step_height:
			global_position.y += step_h + 0.04
			global_position += step_dir * 0.12
			velocity.y = 0.0

func check_hit() -> void:
	if not attack_area:
		return
	var total_dmg: int = Balance.punch_damage + SaveData.lvl_strength * 5 + SaveData.arena_bonus_dmg
	var hit_anyone = false
	for body in attack_area.get_overlapping_bodies():
		if body != self and body.has_method("take_damage"):
			body.take_damage(total_dmg)
			hit_anyone = true

	if hit_anyone:
		AudioManager.play("hit", 0.12)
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
		if SaveData.arena_double_ult_chance > 0.0 and randf() < SaveData.arena_double_ult_chance:
			await get_tree().create_timer(0.18).timeout
			if is_inside_tree():
				spawn_wind_gust()
				update_hud(Color(0.85, 0.4, 1.0, 0.25))
		await get_tree().create_timer(0.5 / 1.5).timeout
		anim.speed_scale = 1.0
		is_ulting = false

func heal_from_blood() -> void:
	var max_h: float = float(get_effective_max_hp())
	var hp_ratio: float = clampf(float(hp) / maxf(max_h, 1.0), 0.0, 1.0)

	var min_h: float = float(Balance.get("blood_heal_min")) if Balance.get("blood_heal_min") != null else 3.0
	var max_heal_val: float = float(Balance.get("blood_heal_max")) if Balance.get("blood_heal_max") != null else 11.0
	var curve: float = float(Balance.get("blood_heal_curve")) if Balance.get("blood_heal_curve") != null else 1.5
	var trauma_mult: float = float(Balance.get("trauma_heal_mult")) if Balance.get("trauma_heal_mult") != null else 0.35

	var missing_factor: float = pow(1.0 - hp_ratio, curve)
	var raw_heal: float = lerpf(min_h, max_heal_val, missing_factor)

	if trauma_timer > 0.0:
		raw_heal *= trauma_mult

	var final_heal: int = maxi(1, int(round(raw_heal)))
	heal(final_heal)


func _physics_process(delta: float) -> void:
	if not velocity.is_finite():
		velocity = Vector3.ZERO

	if shake_strength > 0.0:
		shake_strength = move_toward(shake_strength, 0.0, shake_decay * 0.016)
		$Camera3D.h_offset = randf_range(-shake_strength, shake_strength)
		$Camera3D.v_offset = randf_range(-shake_strength, shake_strength)
	else:
		$Camera3D.h_offset = 0.0
		$Camera3D.v_offset = 0.0

	if trauma_timer > 0.0:
		trauma_timer -= delta
	if punch_timer > 0.0:
		punch_timer -= delta
	if parry_timer > 0.0:
		parry_timer -= delta
	if ult_cd_timer > 0.0:
		ult_cd_timer = maxf(0.0, ult_cd_timer - delta)
	if is_instance_valid(hud) and hud.has_method("update_ult_cooldown"):
		hud.update_ult_cooldown(ult_cd_timer, ULT_COOLDOWN, Balance.ult_mode)

	punch_roll_offset = lerp(punch_roll_offset, 0.0, 9.0 * delta)
	punch_yaw_offset = lerp(punch_yaw_offset, 0.0, 9.0 * delta)

	if InputMap.has_action("Ab_slide") and Input.is_action_just_pressed("Ab_slide"):
		start_slide_or_slam()

	if is_slamming:
		velocity = slam_direction * Balance.slam_dive_speed
		move_and_slide()
		if is_on_floor():
			velocity = Vector3.ZERO
			trigger_slam_impact()
		return

	if not is_blocking and shield_pressure > 0.0:
		shield_pressure = move_toward(shield_pressure, 0.0, Balance.shield_recovery_rate * delta)
		if shield_pressure <= 0.0:
			shield_broken = false
	if is_instance_valid(hud):
		hud.update_shield(shield_pressure, Balance.shield_max_pressure)

	if Input.is_action_just_pressed("Ab_ult") and not is_ulting:
		use_ult()

	if not is_ulting:
		var rmb = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if rmb and not is_blocking and not shield_broken:
			start_block()
		elif not rmb and is_blocking:
			stop_block()

		if not is_blocking and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if punch_timer <= 0.0 and not is_looking_at_terminal():
				play_punch()

	var inputDirection2D = Input.get_vector("Mv_left", "Mv_right", "Mv_forward", "Mv_backward")
	var inputDirection3D = Vector3(inputDirection2D.x, 0.0, inputDirection2D.y)
	var direction = (transform.basis * inputDirection3D).normalized()
	var is_sprinting = Input.is_action_pressed("Md_run") and direction != Vector3.ZERO

	var target_tilt: float = -inputDirection2D.x * Balance.cam_tilt_angle + punch_roll_offset
	$Camera3D.rotation_degrees.z = lerp($Camera3D.rotation_degrees.z, target_tilt, Balance.cam_tilt_speed * delta)
	$Camera3D.rotation_degrees.y = punch_yaw_offset

	var base_cam_y: float = default_cam_y - 0.75 if is_sliding else default_cam_y
	if is_on_floor() and direction != Vector3.ZERO and not is_sliding and not is_slamming:
		var bob_mult: float = 1.35 if is_sprinting else 1.0
		bob_timer += delta * Balance.cam_bob_freq * bob_mult
		var bob_offset: float = sin(bob_timer) * Balance.cam_bob_amp * bob_mult
		$Camera3D.position.y = lerp($Camera3D.position.y, base_cam_y + bob_offset, 14.0 * delta)
		step_sound_timer -= delta * (1.3 if is_sprinting else 1.0)
		if step_sound_timer <= 0.0:
			step_sound_timer = 0.42
			AudioManager.play("step", 0.14, -8.0)
	else:
		bob_timer = 0.0
		step_sound_timer = 0.06
		$Camera3D.position.y = move_toward($Camera3D.position.y, base_cam_y, 8.0 * delta)

	var current_speed: float = (Balance.player_sprint_speed if is_sprinting else Balance.player_walk_speed) + SaveData.lvl_speed * 1.5 + SaveData.arena_bonus_speed

	if is_instance_valid(parry_indicator):
		parry_indicator.visible = SaveData.perk_parry_glow and is_blocking and (parry_timer > 0.0)

	if is_instance_valid(hud) and hud.is_mirror_active():
		var back_offset := transform.basis.z * 0.45 + Vector3.UP * 0.15
		hud.update_mirror($Camera3D.global_position + back_offset, rotation.y)

	if is_sliding:
		velocity.x = slide_velocity.x
		velocity.z = slide_velocity.z
		slide_velocity = slide_velocity.move_toward(Vector3.ZERO, Balance.slide_friction * delta)
		if slide_velocity.length() <= Balance.player_walk_speed:
			is_sliding = false
	elif SaveData.curse_ice_feet:
		velocity.x = move_toward(velocity.x, direction.x * current_speed, 14.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * current_speed, 14.0 * delta)
	else:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed

	if is_on_floor():
		coyote_timer = Balance.coyote_time
	else:
		coyote_timer = max(0.0, coyote_timer - delta)

	velocity.y -= Balance.player_gravity * delta
	if Input.is_action_just_pressed("Ab_jump") and coyote_timer > 0.0:
		coyote_timer = 0.0
		is_sliding = false
		velocity.y = Balance.player_jump_force
	elif Input.is_action_just_released("Ab_jump") and velocity.y > 0:
		velocity.y = -1

	# Отскок от головы врага при падении (как в ULTRAKILL)
	if not is_on_floor() and velocity.y < -2.0 and not is_slamming:
		for e in get_tree().get_nodes_in_group("enemy"):
			if is_instance_valid(e) and not e.get("is_dead"):
				if global_position.distance_to(e.global_position) < 1.35 and global_position.y > e.global_position.y + 0.5:
					velocity.y = Balance.player_jump_force * 0.85
					break

	handle_step_up(direction)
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
				if (is_sprinting or is_sliding):
					if anim.current_animation != "rig|Sprint_Type_2":
						anim.play("rig|Sprint_Type_2", 0.12)
				elif direction != Vector3.ZERO:
					var walk_anim := "rig|Walk" if anim.has_animation("rig|Walk") else "rig|Idle"
					if anim.current_animation != walk_anim:
						anim.play(walk_anim, 0.15)
				elif anim.current_animation != "rig|Idle":
					anim.play("rig|Idle", 0.15)

	was_on_floor = on_floor

func spawn_wind_gust() -> void:
	AudioManager.play("ult", 0.08)
	var gust = WIND_SCENE.instantiate()
	if Balance.ult_mode == 1:
		gust.is_jump_mode = true
	get_tree().current_scene.add_child(gust)
	gust.global_transform = $Camera3D.global_transform
	gust.position -= $Camera3D.global_transform.basis.z * 1.2

	if Balance.ult_mode == 1:
		var cam_forward: Vector3 = -$Camera3D.global_transform.basis.z
		var horiz_dir := Vector3(cam_forward.x, 0.0, cam_forward.z)
		if horiz_dir.length() > 0.01:
			horiz_dir = horiz_dir.normalized()

		velocity.y = Balance.ult_jump_up_force
		velocity.x += horiz_dir.x * Balance.ult_jump_forward_force
		velocity.z += horiz_dir.z * Balance.ult_jump_forward_force
		add_camera_shake(Balance.shake_block)

func on_shield_hit_bullet(bullet: Node3D, shield: Area3D) -> void:
	if parry_timer > 0.0:
		AudioManager.play("parry", 0.05)
		bullet.parry(-$Camera3D.global_transform.basis.z.normalized())
		update_hud(Color(1.0, 0.9, 0.2, 0.25))
		add_camera_shake(Balance.shake_punch_hit * 1.3)
		trigger_hitstop(Balance.hitstop_duration * 1.5)
		return

	add_camera_shake(Balance.shake_block)
	if SaveData.curse_no_shield:
		shield_pressure = Balance.shield_max_pressure + 10.0
	else:
		shield_pressure += bullet.pressure_cost

	if shield_pressure > Balance.shield_max_pressure:
		shield_broken = true
		add_camera_shake(Balance.shake_damage)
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

func take_damage(amount: int) -> void:
	amount = int(round(amount * SaveData.curse_damage_taken_mult))
	if is_blocking:
		amount = int(amount * Balance.block_melee_mult)
		AudioManager.play("block", 0.1)
		add_camera_shake(Balance.shake_block)
	else:
		AudioManager.play("hurt", 0.1)
		add_camera_shake(Balance.shake_damage)
		var t_dur: float = float(Balance.get("trauma_duration")) if Balance.get("trauma_duration") != null else 0.9
		trauma_timer = t_dur
	var max_h := get_effective_max_hp()
	hp = clamp(hp - amount, 0, max_h)
	update_hud(Color(1.0, 0.0, 0.0, 0.35))
	if hp <= 0 and not is_dead:
		var level := get_tree().current_scene
		if level and level.has_method("on_player_died"):
			level.on_player_died()
			return

		is_dead = true
		var death_ui := DEATH_SCENE.instantiate()
		get_tree().current_scene.add_child(death_ui)




func heal(amount: int) -> void:
	var max_h := get_effective_max_hp()
	if hp >= max_h:
		return
	hp = clamp(hp + amount, 0, max_h)
	update_hud(Color(0.2, 1.0, 0.3, 0.2))

func update_hud(flash_col: Color) -> void:
	if is_instance_valid(hud):
		hud.update_health(hp, get_effective_max_hp(), flash_col)

func add_camera_shake(amount: float) -> void:
	if not SaveData.screen_shake_enabled:
		return
	shake_decay = 2.5
	shake_strength = max(shake_strength, amount)

func trigger_hitstop(duration: float) -> void:
	if Engine.time_scale == 0.0:
		return

	Engine.time_scale = 0.0
	if anim and is_punching:
		anim.pause()

	await get_tree().create_timer(duration, true, false, true).timeout

	if is_inside_tree():
		Engine.time_scale = 1.0
		if anim and is_punching:
			anim.play()

func revive() -> void:
	hp = get_effective_max_hp()
	velocity = Vector3.ZERO
	shield_pressure = 0.0
	shield_broken = false
	trauma_timer = 0.0
	update_hud(Color(0.2, 1.0, 0.4, 0.2))

func get_height_above_floor() -> float:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.2, global_position + Vector3.DOWN * 20.0)
	query.collision_mask = 1
	query.exclude = [self]
	var hit := space.intersect_ray(query)
	if hit:
		return global_position.distance_to(hit.position)
	return 20.0

func start_slide_or_slam() -> void:
	if is_slamming or is_sliding:
		return

	if is_on_floor():
		is_sliding = true
		var input_dir := Input.get_vector("Mv_left", "Mv_right", "Mv_forward", "Mv_backward")
		var wish_dir := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
		if wish_dir == Vector3.ZERO:
			wish_dir = -transform.basis.z.normalized()
		slide_velocity = wish_dir * Balance.slide_dash_speed
		add_camera_shake(Balance.shake_block)
		return

	if get_height_above_floor() >= Balance.slam_min_height:
		is_slamming = true
		var cam_dir: Vector3 = -$Camera3D.global_transform.basis.z.normalized()
		var max_angle: float = deg_to_rad(22.0)
		var angle_to_down: float = cam_dir.angle_to(Vector3.DOWN)

		if angle_to_down <= max_angle:
			slam_direction = cam_dir
		else:
			var horiz := Vector3(cam_dir.x, 0.0, cam_dir.z)
			if horiz.length() < 0.01:
				slam_direction = Vector3.DOWN
			else:
				horiz = horiz.normalized()
				slam_direction = (Vector3.DOWN * cos(max_angle) + horiz * sin(max_angle)).normalized()

func trigger_slam_impact() -> void:
	
	is_slamming = false
	if SaveData.screen_shake_enabled:
		AudioManager.play("slam", 0.1)
		shake_strength = 0.35
		shake_decay = 1.2
	
	var launch_force: float = Balance.get("slam_enemy_launch") if Balance.get("slam_enemy_launch") != null else 12.0

	for body in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(body) or not (body is CharacterBody3D):
			continue
		var dist := global_position.distance_to(body.global_position)
		if dist <= Balance.slam_radius:
			var diff := Vector3(body.global_position.x - global_position.x, 0.0, body.global_position.z - global_position.z)
			var push_dir := diff.normalized() if diff.length_squared() > 0.01 else Vector3(1.0, 0.0, 0.0)

			if "velocity" in body:
				body.velocity.x = push_dir.x * 6.0
				body.velocity.y = launch_force
				body.velocity.z = push_dir.z * 6.0

			if body.has_method("take_damage"):
				body.take_damage(Balance.slam_damage)

func is_looking_at_terminal() -> bool:
	var space := get_world_3d().direct_space_state
	var from: Vector3 = $Camera3D.global_position
	var to: Vector3 = from - $Camera3D.global_transform.basis.z * 3.5
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := space.intersect_ray(query)
	return hit and hit.collider.name == "ScreenArea"

func apply_coin_upgrades() -> void:
	if not parry_indicator:
		parry_indicator = MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.06
		sphere.height = 0.12
		parry_indicator.mesh = sphere
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.9, 0.1)
		parry_indicator.material_override = mat
		$Camera3D.add_child(parry_indicator)
		parry_indicator.position = Vector3(-0.35, -0.22, -0.55)
	parry_indicator.visible = false

	if is_instance_valid(hud):
		hud.set_mirror_enabled(SaveData.perk_mirror)
