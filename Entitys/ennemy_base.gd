class_name EnemyBase
extends CharacterBody3D

enum EnemyType { RUNNER, TURRET, BOSS }
@export var enemy_type: EnemyType = EnemyType.RUNNER

@export_group("Behavior")
@export var shoot_release_delay: float = 2.49
@export var can_move: bool = true
@export var can_melee: bool = true
@export var can_shoot: bool = false
@export var melee_range: float = 1.9
@export var shoot_range: float = 18.0
@export var melee_cooldown: float = 1.0
@export var shoot_cooldown: float = 1.5
@export var aggro_range: float = 35.0
@export var bullet_scene: PackedScene = preload("res://Entitys/enemy_bullet.tscn")

@export_group("Stats & Visuals")
@export var hp_multiplier: float = 1.0
@export var speed_multiplier: float = 1.0
@export var damage_multiplier: float = 1.0
@export var bullet_speed_multiplier: float = 1.0
@export var visual_scale: Vector3 = Vector3.ONE
@export var custom_run_anim: String = ""
@export var run_anim_speed_scale: float = 1.0
@export var body_tint: Color = Color.WHITE
@export var glow_color: Color = Color.BLACK
@export var glow_energy: float = 0.0
@export var metallic_val: float = 0.0
@export var roughness_val: float = 0.5
@export var use_laser_sight: bool = false

const ANIMS = {
	"idle": "IDLE ",
	"drunk_idle": "DRUNK IDLE ",
	"drunk_rare": "DRUNK IDLE RARE",
	"walk": "sexy-walking ",
	"run": "RUNNING",
	"fall": "FALLING",
	"shoot": "FIREBALL",
	"punch_r": ["PUNCH RIGHT", "PUNCH RIGHT LOW", "PUNCH ELBOW RIGHT"],
	"punch_l": ["PUNCH LEFT"],
	"hit_light": ["HIT IN", "LOW HIT IN"],
	"hit_heavy": ["BIG HIT IN", "BIG HIT IN 2"],
	"death": ["DEATH BAKWARD", "DEATH FORWARD"]
}

@onready var anim: AnimationPlayer = find_child("AnimationPlayer", true, false)
@onready var model_node: Node3D = get_node_or_null("mannequin white")
@onready var nav_agent: NavigationAgent3D = find_child("NavigationAgent3D", true, false)

var hp: int = 50
var is_boss: bool = false
var is_dead: bool = false
var is_busy: bool = false
var next_punch_right: bool = true
var chosen_idle: String = "IDLE "
var is_blind: bool = false

var is_winding_up: bool = false

# Пьяное состояние
var is_drunk: bool = false
var drunk_rare_timer: float = 0.0
var drunk_rare_duration: float = 3.0
var resolved_drunk_rare: String = ""

var player: Node3D = null
var melee_timer: float = 0.0
var shoot_timer: float = 1.0
var path_timer: float = 0.0
var is_wind_launched: bool = false
var slam_damage: int = 0

# Лазерный прицел
var laser_beam: MeshInstance3D
var laser_mat: StandardMaterial3D
var is_aiming: bool = false
var locked_aim_target: Vector3 = Vector3.ZERO
var laser_locked: bool = false

func _ready() -> void:
	collision_layer = 2 
	collision_mask = 3  


	add_to_group("enemy")
	player = get_tree().get_first_node_in_group("player")
	is_boss = (enemy_type == EnemyType.BOSS)

	var r_hp = Balance.get("runner_hp") if Balance.get("runner_hp") != null else 50
	var t_hp = Balance.get("turret_hp") if Balance.get("turret_hp") != null else 80
	var base_hp: int = r_hp if enemy_type == EnemyType.RUNNER else t_hp
	hp = maxi(1, int(round(base_hp * hp_multiplier)))


	is_drunk = randf() < 0.08
	chosen_idle = ANIMS["drunk_idle"] if is_drunk else ANIMS["idle"]

	if not model_node:
		for child in get_children():
			if child is Node3D and not child is CollisionShape3D and not child is RayCast3D and not child is NavigationAgent3D:
				model_node = child
				break

	apply_visual_style()

	if model_node and visual_scale != Vector3.ONE:
		model_node.scale = visual_scale

	if anim:
		anim.animation_finished.connect(_on_animation_finished)
		if anim.has_animation(chosen_idle):
			anim.play(chosen_idle)

		if custom_run_anim != "":
			var clean_target := custom_run_anim.strip_edges().to_lower()
			for a in anim.get_animation_list():
				if a.strip_edges().to_lower() == clean_target:
					custom_run_anim = a
					var anim_res := anim.get_animation(a)
					if anim_res:
						anim_res.loop_mode = Animation.LOOP_LINEAR
					break

		if is_drunk:
			var target_rare := str(ANIMS["drunk_rare"]).strip_edges().to_lower()
			for a in anim.get_animation_list():
				if a.strip_edges().to_lower() == target_rare:
					resolved_drunk_rare = a
					var res := anim.get_animation(a)
					if res:
						drunk_rare_duration = maxf(res.length, 1.0)
					break
			schedule_next_drunk_rare()

	if nav_agent:
		nav_agent.path_desired_distance = 1.0
		nav_agent.target_desired_distance = maxf(melee_range - 0.3, 0.6)
		nav_agent.avoidance_enabled = false

	if can_shoot and use_laser_sight:
		setup_laser_beam()

func schedule_next_drunk_rare() -> void:
	var cycles := randi_range(2, 18)
	drunk_rare_timer = float(cycles) * drunk_rare_duration

func apply_visual_style() -> void:
	if body_tint == Color.WHITE and glow_energy <= 0.0 and metallic_val <= 0.0:
		return
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh_inst := node as MeshInstance3D
		if not mesh_inst or not mesh_inst.mesh:
			continue
		for surf_idx in mesh_inst.mesh.get_surface_count():
			var mat := mesh_inst.get_active_material(surf_idx)
			var new_mat := (mat.duplicate() if mat is StandardMaterial3D else StandardMaterial3D.new()) as StandardMaterial3D
			new_mat.albedo_color = body_tint
			new_mat.metallic = metallic_val
			new_mat.roughness = roughness_val
			if glow_energy > 0.0:
				new_mat.emission_enabled = true
				new_mat.emission = glow_color
				new_mat.emission_energy_multiplier = glow_energy
			mesh_inst.set_surface_override_material(surf_idx, new_mat)
func setup_laser_beam() -> void:
	laser_beam = MeshInstance3D.new()
	laser_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035, 0.035, 1.0)
	laser_beam.mesh = mesh

	laser_mat = StandardMaterial3D.new()
	laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	laser_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	laser_mat.albedo_color = Color(1.0, 0.5, 0.1, 0.45)
	laser_beam.material_override = laser_mat

	laser_beam.hide()
	get_tree().current_scene.call_deferred("add_child", laser_beam)

func _process(_delta: float) -> void:
	if not is_aiming or not is_instance_valid(laser_beam) or is_dead or is_wind_launched:
		if is_instance_valid(laser_beam):
			laser_beam.hide()
		return

	var start_pos := global_position + Vector3.UP * (1.4 * visual_scale.y) - global_transform.basis.z * (0.6 * visual_scale.z)
	var target_pos := locked_aim_target
	if not laser_locked and is_instance_valid(player):
		target_pos = player.global_position + Vector3.UP * 1.35
		locked_aim_target = target_pos

	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(start_pos, target_pos)
	query.collision_mask = 1
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if hit:
		target_pos = hit.position

	var dist := start_pos.distance_to(target_pos)
	if dist > 0.1:
		laser_beam.show()
		laser_beam.global_position = start_pos.lerp(target_pos, 0.5)
		laser_beam.look_at(target_pos, Vector3.UP)
		laser_beam.scale = Vector3(1.0, 1.0, dist)

func _physics_process(delta: float) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return

	if not global_position.is_finite() or not velocity.is_finite():
		queue_free()
		return

	if model_node:
		model_node.position.x = 0.0
		model_node.position.z = 0.0

	var on_floor := is_on_floor()
	if not on_floor:
		velocity.y -= 24.0 * delta

	if is_dead:
		if on_floor:
			velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 40.0 * delta)
		if is_inside_tree():
			move_and_slide()
		return

	if is_wind_launched:
		is_busy = false
		is_aiming = false
		play_locomotion_anim(ANIMS["fall"])
		velocity.y -= 10.0 * delta
		velocity.x = move_toward(velocity.x, 0.0, 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 4.0 * delta)

		var collision := move_and_collide(velocity * delta)
		if collision:
			var normal := collision.get_normal()
			if abs(normal.y) < 0.5:
				is_wind_launched = false
				global_position += normal * 0.25
				velocity = Vector3.ZERO
				take_damage(slam_damage)
			elif normal.y >= 0.5 and velocity.y <= 0.0:
				is_wind_launched = false
				velocity.y = 0.0
		return

	if melee_timer > 0.0:
		melee_timer -= delta
	if shoot_timer > 0.0:
		shoot_timer -= delta

	if is_instance_valid(player) and player.is_inside_tree() and not is_blind:
		var dist := global_position.distance_to(player.global_position)
		if dist <= aggro_range:
			update_navigation_and_move(delta, dist, on_floor)
			update_combat(dist)
		else:
			stop_horizontal_movement(delta, on_floor)
			play_locomotion_anim(chosen_idle)
	else:
		stop_horizontal_movement(delta, on_floor)
		play_locomotion_anim(chosen_idle)

	if is_drunk and not is_dead and not is_busy and resolved_drunk_rare != "":
		if anim and anim.current_animation == chosen_idle:
			drunk_rare_timer -= delta
			if drunk_rare_timer <= 0.0:
				is_busy = true
				anim.play(resolved_drunk_rare, 0.2)
				schedule_next_drunk_rare()

	if not is_inside_tree() or is_queued_for_deletion():
		return

	try_step_up(delta, on_floor)

	if not is_inside_tree():
		return
	move_and_slide()

func try_step_up(delta: float, on_floor: bool) -> void:
	if not is_inside_tree() or not on_floor or not can_move or is_busy:
		return
	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	if horiz_vel.length_squared() < 0.1:
		return

	if is_on_wall():
		var dir := horiz_vel.normalized()
		var space := get_world_3d().direct_space_state
		var high_from := global_position + Vector3.UP * (0.65 * visual_scale.y)
		var high_query := PhysicsRayQueryParameters3D.create(high_from, high_from + dir * (0.85 * visual_scale.z))
		high_query.collision_mask = 1
		high_query.exclude = [get_rid()]
		var high_hit := space.intersect_ray(high_query)

		if not high_hit:
			global_position.y += 7.5 * delta

func update_navigation_and_move(delta: float, dist: float, on_floor: bool) -> void:
	if is_busy or not can_move:
		stop_horizontal_movement(delta, on_floor)
		if not laser_locked:
			look_at_target(player.global_position, delta)
		if not is_busy:
			play_locomotion_anim(chosen_idle)
		return

	if dist <= melee_range and has_line_of_sight():
		stop_horizontal_movement(delta, on_floor)
		look_at_target(player.global_position, delta)
		if on_floor:
			play_locomotion_anim(chosen_idle)
		return

	var move_target := player.global_position

	if nav_agent and NavigationServer3D.map_get_iteration_id(nav_agent.get_navigation_map()) > 0:
		path_timer -= delta
		if path_timer <= 0.0:
			nav_agent.target_position = player.global_position
			path_timer = 0.25

		if not nav_agent.is_navigation_finished():
			var next_pt := nav_agent.get_next_path_position()
			var flat_dist_sq := Vector2(next_pt.x - global_position.x, next_pt.z - global_position.z).length_squared()
			if flat_dist_sq < 0.04:
				var path := nav_agent.get_current_navigation_path()
				var idx := nav_agent.get_current_navigation_path_index()
				if idx + 1 < path.size():
					next_pt = path[idx + 1]
			move_target = next_pt

	var to_target := Vector3(move_target.x - global_position.x, 0.0, move_target.z - global_position.z)
	var speed: float = clampf(Balance.runner_speed * speed_multiplier, 1.0, 25.0)

	if to_target.length_squared() > 0.01:
		var dir := to_target.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		look_at_target(global_position + dir, delta)

		if on_floor:
			var move_anim: String = custom_run_anim if custom_run_anim != "" else ANIMS["run"]
			var anim_spd: float = run_anim_speed_scale if custom_run_anim != "" else clampf(speed_multiplier, 0.5, 2.0)
			play_locomotion_anim(move_anim, anim_spd)
		elif velocity.y < -3.5:
			play_locomotion_anim(ANIMS["fall"])
	else:
		stop_horizontal_movement(delta, on_floor)
		if on_floor:
			play_locomotion_anim(chosen_idle)
func stop_horizontal_movement(delta: float, on_floor: bool) -> void:
	if on_floor:
		velocity.x = move_toward(velocity.x, 0.0, 60.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 60.0 * delta)

func look_at_target(target_pos: Vector3, delta: float) -> void:
	var dx := target_pos.x - global_position.x
	var dz := target_pos.z - global_position.z
	if dx * dx + dz * dz > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(-dx, -dz), delta * 12.0)

func update_combat(dist: float) -> void:
	if is_busy or is_dead:
		return

	if can_melee and dist <= melee_range and melee_timer <= 0.0:
		perform_melee_attack(player)
		melee_timer = melee_cooldown
		return

	if can_shoot and dist <= shoot_range and shoot_timer <= 0.0:
		if has_line_of_sight():
			shoot_timer = shoot_cooldown + shoot_release_delay
			shoot_at_player()

func perform_melee() -> void:
	if is_instance_valid(player) and player.has_method("take_damage"):
		player.take_damage(int(round(Balance.runner_melee_damage * damage_multiplier)))

	if anim:
		is_busy = true
		var pool: Array = ANIMS["punch_r"] if next_punch_right else ANIMS["punch_l"]
		var chosen_punch: String = str(pool.pick_random())
		if anim.has_animation(chosen_punch):
			anim.play(chosen_punch, 0.1, 1.4)
		else:
			is_busy = false
		next_punch_right = not next_punch_right

func shoot_at_player() -> void:
	if not is_instance_valid(player) or not bullet_scene:
		return

	is_busy = true
	if use_laser_sight:
		is_aiming = true
		laser_locked = false
		if laser_mat:
			laser_mat.albedo_color = Color(1.0, 0.65, 0.1, 0.4)

	if anim and anim.has_animation(ANIMS["shoot"]):
		anim.play(ANIMS["shoot"], 0.1)

	if use_laser_sight:
		await get_tree().create_timer(1.8).timeout
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if is_dead or is_wind_launched or not is_instance_valid(player):
			is_aiming = false
			is_busy = false
			return

		laser_locked = true
		if laser_mat:
			laser_mat.albedo_color = Color(1.0, 0.05, 0.05, 0.9)

		await get_tree().create_timer(maxf(shoot_release_delay - 1.8, 0.1)).timeout
		is_aiming = false
	else:
		await get_tree().create_timer(shoot_release_delay).timeout

	if not is_instance_valid(self) or not is_inside_tree():
		return
	if is_dead or is_wind_launched or not is_instance_valid(player):
		is_busy = false
		return
	AudioManager.play("shoot", 0.12, -3.0)
	spawn_bullet()
	shoot_timer = shoot_cooldown
	is_busy = false

func spawn_bullet() -> void:
	if not is_instance_valid(player) or not bullet_scene:
		return

	var bullet := bullet_scene.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position + Vector3.UP * (1.4 * visual_scale.y) - global_transform.basis.z * (0.8 * visual_scale.z)
	bullet.shooter = self

	var b_speed: float = (Balance.boss_bullet_speed if enemy_type == EnemyType.BOSS else Balance.turret_bullet_speed) * bullet_speed_multiplier
	var b_dmg: int = int(round((Balance.boss_bullet_damage if enemy_type == EnemyType.BOSS else Balance.turret_bullet_damage) * damage_multiplier))
	var b_press: float = Balance.boss_bullet_pressure if enemy_type == EnemyType.BOSS else Balance.turret_bullet_pressure
	var b_head: Color = glow_color if glow_energy > 0.0 else (Balance.boss_head_color if enemy_type == EnemyType.BOSS else Balance.turret_head_color)
	var b_tail: Color = glow_color if glow_energy > 0.0 else (Balance.boss_tail_color if enemy_type == EnemyType.BOSS else Balance.turret_tail_color)

	bullet.setup_bullet(b_speed, b_dmg, b_press, b_head, b_tail)

	var aim_target := locked_aim_target if (use_laser_sight and laser_locked) else (player.global_position + Vector3.UP * 1.55)
	var dir: Vector3 = aim_target - bullet.global_position
	bullet.direction = dir.normalized() if dir.length_squared() > 0.001 else -global_transform.basis.z

func take_damage(amount: int) -> void:
	if is_dead:
		return
	hp -= amount

	if is_instance_valid(player) and global_position.distance_to(player.global_position) < Balance.blood_heal_range:
		if player.has_method("heal_from_blood"):
			player.heal_from_blood()
		elif player.has_method("heal"):
			player.heal(Balance.blood_heal_amount)

	if is_instance_valid(player) and not is_wind_launched and can_move:
		var push_dir := Vector3(global_position.x - player.global_position.x, 0.0, global_position.z - player.global_position.z)
		if push_dir.length_squared() > 0.001:
			push_dir = push_dir.normalized()
			velocity.x = push_dir.x * 5.0
			velocity.z = push_dir.z * 5.0

	if hp <= 0:
		die()
	elif anim and is_on_floor() and not is_aiming:
		is_busy = true
		var hit_pool: Array = ANIMS["hit_heavy"] if amount >= 30 else ANIMS["hit_light"]
		var chosen_hit: String = str(hit_pool.pick_random())
		if anim.has_animation(chosen_hit):
			anim.play(chosen_hit, 0.05, 1.5)
		else:
			is_busy = false

func apply_wind_push(dir: Vector3, force: float, base_dmg: int, wall_dmg: int) -> void:
	take_damage(base_dmg)
	if hp > 0:
		is_wind_launched = true
		is_aiming = false
		slam_damage = wall_dmg
		var flat_dir := Vector3(dir.x, 0.0, dir.z)
		if flat_dir.length_squared() > 0.001:
			flat_dir = flat_dir.normalized()
			velocity = flat_dir * force + Vector3.UP * 6.5

func die() -> void:
	AudioManager.play("enemy_die", 0.15)
	if is_dead:
		return
	is_dead = true
	SaveData.arena_kills += 1
	is_aiming = false
	collision_layer = 0
	collision_mask = 1
	

	if anim:
		var death_anim: String = str(ANIMS["death"].pick_random())
		if anim.has_animation(death_anim):
			anim.play(death_anim, 0.05, 3.5)

	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(self):
		queue_free()

func play_locomotion_anim(anim_name: String, custom_speed: float = 1.0) -> void:
	if not anim or is_busy or is_dead:
		return
	if anim.has_animation(anim_name):
		if anim.current_animation != anim_name:
			anim.play(anim_name, 0.15, custom_speed)
		else:
			anim.speed_scale = custom_speed

func _on_animation_finished(anim_name: StringName) -> void:
	if is_dead:
		return
	if anim_name == ANIMS["shoot"]:
		return
	if anim_name != ANIMS["run"] and anim_name != ANIMS["walk"] and anim_name != chosen_idle and anim_name != custom_run_anim:
		is_busy = false

func set_blind_mode(blind: bool) -> void:
	is_blind = blind
	if is_blind:
		is_aiming = false
		velocity.x = 0.0
		velocity.z = 0.0
		play_locomotion_anim(chosen_idle)

func has_line_of_sight() -> bool:
	if not is_inside_tree() or not is_instance_valid(player) or not player.is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	var forward := -global_transform.basis.z.normalized()
	var eye_height := 1.6 * visual_scale.y
	var forward_offset := 0.5 * visual_scale.z
	var from := global_position + Vector3.UP * eye_height + forward * forward_offset
	var to := player.global_position + Vector3.UP * 1.4
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.hit_from_inside = false
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	return not hit or hit.collider == player

func _exit_tree() -> void:
	if is_instance_valid(laser_beam):
		laser_beam.queue_free()

func perform_melee_attack(target: Node3D) -> void:
	if is_winding_up or is_dead:
		return
	is_winding_up = true
	is_busy = true
	melee_timer = melee_cooldown


	var punch_list: Array = ANIMS["punch_r"] if next_punch_right else ANIMS["punch_l"]
	next_punch_right = not next_punch_right
	var chosen_punch: String = punch_list.pick_random()

	if anim:
		var clean_target := chosen_punch.strip_edges().to_lower()
		for a_name in anim.get_animation_list():
			if str(a_name).strip_edges().to_lower() == clean_target:
				anim.play(a_name, 0.08, 1.1)
				break


	await get_tree().create_timer(0.5).timeout

	is_winding_up = false
	is_busy = false


	if not is_inside_tree() or is_dead or not is_instance_valid(target):
		return
	if not is_on_floor():
		return

	var hit_range: float = melee_range + 0.7
	if global_position.distance_to(target.global_position) <= hit_range:
		if target.has_method("take_damage"):
			var base_dmg: float = float(Balance.get("runner_damage")) if Balance.get("runner_damage") != null else (float(Balance.get("melee_damage")) if Balance.get("melee_damage") != null else 15.0)
			var dmg := int(round(base_dmg * damage_multiplier))
			target.take_damage(dmg)
