extends Node3D

@export_group("Модули арены (Тайлы)")
@export var tile_scenes: Array[PackedScene] = []
@export var tile_size: float = 10.0
@export var grid_radius: int = 2

@export_group("Материалы тайлов по волнам")
@export var materials_early_waves: Array[Material] = []
@export var materials_mid_waves: Array[Material] = []
@export var materials_late_waves: Array[Material] = []

@export_group("Сцены врагов")
@export var runner_scene: PackedScene = preload("res://Entitys/ennemy_runner.tscn")
@export var berserker_scene: PackedScene
@export var mage_scene: PackedScene
@export var juggernaut_scene: PackedScene
@export var turret_scene: PackedScene = preload("res://Entitys/ennemy_turret.tscn")
@export var sniper_scene: PackedScene

@export_group("Высоты Платформы и Лавы")
@export var platform_base_y: float = 11.5
@export var platform_float_y: float = 14.5
@export var lava_low_y: float = -5.0
@export var lava_high_y: float = 10.8
@export var lava_damage_per_sec: int = 35

@onready var nav_region: NavigationRegion3D = find_child("NavigationRegion3D", true, false)
@onready var tiles_container: Node3D = find_child("TilesContainer", true, false)
@onready var enemies_container: Node3D = find_child("EnemiesContainer", true, false)
@onready var rescue_raft: AnimatableBody3D = find_child("RescueRaft", true, false)
@onready var lava_body: Area3D = find_child("LavaBody", true, false)

enum State { COMBAT, LAVA_RISING, REBUILDING, DRAINING, LAUNCHING }
var current_state: State = State.COMBAT

var wave_number: int = 0
var total_wave_enemies: int = 0
var lava_dmg_timer: float = 0.0
var is_baking_nav: bool = false

# Переменные для 11-й бесконечной волны
var wave_11_kills: int = 0
var wave_11_spawn_timer: float = 0.0
var wave_11_last_alive_count: int = 0

func _ready() -> void:
	SaveData.reset_arena_buffs()

	if rescue_raft:
		rescue_raft.position = Vector3(0.0, platform_base_y, 0.0)
		rescue_raft.rotation_degrees = Vector3.ZERO
		_ensure_column_pillar()

	if lava_body:
		lava_body.position = Vector3(0.0, lava_low_y, 0.0)

	if nav_region:
		nav_region.bake_finished.connect(_on_nav_bake_finished)

	rebuild_arena_tiles()
	await get_tree().process_frame
	if nav_region and nav_region.navigation_mesh:
		is_baking_nav = true
		nav_region.bake_navigation_mesh(true)
		while is_baking_nav:
			await get_tree().process_frame

	start_next_wave()

func _ensure_column_pillar() -> void:
	if rescue_raft.get_node_or_null("AutoPillar"):
		return
	var pillar_mesh := MeshInstance3D.new()
	pillar_mesh.name = "AutoPillar"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.2
	cyl.bottom_radius = 2.6
	cyl.height = 24.0
	pillar_mesh.mesh = cyl
	pillar_mesh.position = Vector3(0.0, -12.5, 0.0)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.24, 0.28)
	mat.roughness = 0.7
	pillar_mesh.material_override = mat
	rescue_raft.add_child(pillar_mesh)

func _process(delta: float) -> void:
	if lava_body:
		lava_dmg_timer -= delta
		if lava_dmg_timer <= 0.0:
			lava_dmg_timer = 0.4
			for body in lava_body.get_overlapping_bodies():
				if body.is_in_group("player") and body.has_method("take_damage"):
					body.take_damage(int(lava_damage_per_sec * 0.4))
				elif body.is_in_group("enemy") and body.has_method("die"):
					body.die()

	if current_state == State.COMBAT and enemies_container:
		var alive_list: Array = []
		for e in enemies_container.get_children():
			if is_instance_valid(e) and not e.get("is_dead"):
				alive_list.append(e)

		var player := get_tree().get_first_node_in_group("player")
		if player and is_instance_valid(player.get("hud")):
			var cam := get_viewport().get_camera_3d()
			player.hud.update_arena_wave(wave_number, alive_list.size(), total_wave_enemies, alive_list, cam)

		# кранк ту 11
		if wave_number >= 11:
			if alive_list.size() < wave_11_last_alive_count:
				wave_11_kills += (wave_11_last_alive_count - alive_list.size())
			wave_11_last_alive_count = alive_list.size()

			wave_11_spawn_timer -= delta
			# сложность только растет
			var max_concurrent := mini(8 + int(wave_11_kills / 4), 22)
			if wave_11_spawn_timer <= 0.0 and alive_list.size() < max_concurrent:
				var batch_size := mini(1 + int(wave_11_kills / 6), 4)
				spawn_wave_11_reinforcements(batch_size)
				wave_11_last_alive_count += batch_size
				wave_11_spawn_timer = maxf(1.4, 3.8 - float(wave_11_kills) * 0.08)
		else:
			if wave_number > 0 and alive_list.is_empty():
				begin_wave_transition()
func begin_wave_transition() -> void:
	AudioManager.play("lava", 0.05)
	if current_state != State.COMBAT:
		return
	current_state = State.LAVA_RISING

	SaveData.arena_reward_points += 1
	SaveData.curse_used_this_wave = false
	_refresh_terminal_ui()

	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D

	for step in 3:
		var sec_left := 3 - step
		if player:
			if is_instance_valid(player.get("hud")):
				player.hud.show_lava_countdown(sec_left)
			if player.has_method("add_camera_shake"):
				player.add_camera_shake(0.32)
		await get_tree().create_timer(1.0).timeout

	if player and is_instance_valid(player.get("hud")):
		player.hud.hide_lava_countdown()

	if player and player.has_method("add_camera_shake"):
		player.add_camera_shake(0.25)

	var t_rise := create_tween().set_parallel(true)
	t_rise.tween_property(lava_body, "position:y", lava_high_y, 5.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t_rise.tween_property(rescue_raft, "position:y", platform_float_y, 5.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t_rise.finished

	current_state = State.REBUILDING
	cleanup_debris_and_bullets()
	rebuild_arena_tiles()

	if nav_region and nav_region.navigation_mesh:
		is_baking_nav = true
		nav_region.bake_navigation_mesh(true)
		while is_baking_nav:
			await get_tree().process_frame

	await get_tree().create_timer(0.4).timeout

	current_state = State.DRAINING
	var t_drain := create_tween()
	t_drain.tween_property(lava_body, "position:y", lava_low_y, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t_drain.finished

	start_next_wave()

	var t_drop := create_tween()
	t_drop.tween_property(rescue_raft, "position:y", platform_base_y, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await t_drop.finished

	current_state = State.LAUNCHING
	launch_player_from_column()

	await get_tree().create_timer(0.3).timeout
	current_state = State.COMBAT

func _refresh_terminal_ui() -> void:
	for node in get_tree().current_scene.find_children("*", "Control", true, false):
		if node.has_method("update_arena_tab_ui"):
			node.update_arena_tab_ui()

func launch_player_from_column() -> void:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if not is_instance_valid(player):
		return

	var flat_offset := Vector3(player.global_position.x, 0.0, player.global_position.z)
	if flat_offset.length() <= 6.5 and player.global_position.y >= platform_base_y - 1.0:
		var push_dir := flat_offset.normalized() if flat_offset.length_squared() > 0.05 else Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
		player.velocity = push_dir * 20.0 + Vector3.UP * 10.0
		if player.has_method("add_camera_shake"):
			player.add_camera_shake(0.4)
		if player.has_method("update_hud"):
			player.update_hud(Color(1.0, 0.55, 0.1, 0.35))

func rebuild_arena_tiles() -> void:
	if not tiles_container:
		return
	for child in tiles_container.get_children():
		child.queue_free()

	if tile_scenes.is_empty():
		push_warning("В ArenaDirector не добавлены тайлы в Tile Scenes!")
		return

	var rot_angles := [0.0, 90.0, 180.0, 270.0]

	for gx in range(-grid_radius, grid_radius + 1):
		for gz in range(-grid_radius, grid_radius + 1):
			if gx == 0 and gz == 0:
				continue

			var random_scene: PackedScene = tile_scenes.pick_random()
			var tile := random_scene.instantiate() as Node3D
			tiles_container.add_child(tile)

			tile.position = Vector3(gx * tile_size, 0.0, gz * tile_size)
			tile.rotation_degrees.y = rot_angles.pick_random()
			apply_wave_material_to_tile(tile)

func get_current_wave_material_pool() -> Array[Material]:
	if wave_number >= 4 and not materials_late_waves.is_empty():
		return materials_late_waves
	elif wave_number >= 2 and not materials_mid_waves.is_empty():
		return materials_mid_waves
	return materials_early_waves

func apply_wave_material_to_tile(tile: Node3D) -> void:
	var pool := get_current_wave_material_pool()
	if pool.is_empty():
		return
	var chosen_mat: Material = pool.pick_random()
	for node in tile.find_children("*", "MeshInstance3D", true, false):
		var mesh_inst := node as MeshInstance3D
		if mesh_inst:
			mesh_inst.material_override = chosen_mat

func _on_nav_bake_finished() -> void:
	is_baking_nav = false

func _get_floor_spawn_points() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	if tiles_container:
		for marker in tiles_container.find_children("*", "Marker3D", true, false):
			if marker.is_in_group("enemy_spawn"):
				pts.append(marker.global_position)
	if pts.is_empty():
		for i in 8:
			var angle := (TAU / 8.0) * i
			pts.append(Vector3(cos(angle) * tile_size, 1.5, sin(angle) * tile_size))
	return pts

func start_next_wave() -> void:
	wave_number += 1
	wave_11_kills = 0
	wave_11_spawn_timer = 2.5

	var spawn_points := _get_floor_spawn_points()
	spawn_points.shuffle()

	var enemies_to_spawn: Array[PackedScene] = []
	var count := mini(4 + wave_number * 2, 16)

	for i in count:
		var pool: Array[PackedScene] = [runner_scene]
		if turret_scene: pool.append(turret_scene)
		if wave_number >= 2 and berserker_scene: pool.append(berserker_scene)
		if wave_number >= 2 and mage_scene: pool.append(mage_scene)
		if wave_number >= 3 and juggernaut_scene: pool.append(juggernaut_scene)
		# теперь снайперы почти как в ффв
		enemies_to_spawn.append(pool.pick_random())

	for i in enemies_to_spawn.size():
		var scene := enemies_to_spawn[i]
		if not scene or not enemies_container:
			continue
		var enemy := scene.instantiate() as Node3D
		enemies_container.add_child(enemy)
		var pt := spawn_points[i % spawn_points.size()]
		enemy.global_position = pt + Vector3(randf_range(-0.6, 0.6), 0.2, randf_range(-0.6, 0.6))
	var balcony_snipers_count := 0
	if wave_number >= 6 and sniper_scene and enemies_container:
		var balcony_markers := get_tree().get_nodes_in_group("sniper_balcony")
		if not balcony_markers.is_empty():
			balcony_markers.shuffle()
			# С каждой волной после 6-й снайперов на балконах становится больше (от 2 до всех балконов)
			balcony_snipers_count = mini(2 + (wave_number - 6), balcony_markers.size())
			for b_idx in balcony_snipers_count:
				var m := balcony_markers[b_idx] as Node3D
				if is_instance_valid(m):
					var sniper := sniper_scene.instantiate() as Node3D
					enemies_container.add_child(sniper)
					sniper.global_position = m.global_position + Vector3(0.0, 0.2, 0.0)

	total_wave_enemies = enemies_to_spawn.size() + balcony_snipers_count
	wave_11_last_alive_count = total_wave_enemies

func spawn_wave_11_reinforcements(amount: int) -> void:
	if not enemies_container:
		return

	var spawn_points := _get_floor_spawn_points()
	var player := get_tree().get_first_node_in_group("player") as Node3D

	# Сортировка точек спавна
	if is_instance_valid(player):
		var p_pos := player.global_position
		spawn_points.sort_custom(func(a: Vector3, b: Vector3): return a.distance_squared_to(p_pos) > b.distance_squared_to(p_pos))

	var far_points := spawn_points.slice(0, mini(3, spawn_points.size()))

	var pool: Array[PackedScene] = [runner_scene]
	if turret_scene: pool.append(turret_scene)
	if berserker_scene: pool.append(berserker_scene)
	if mage_scene: pool.append(mage_scene)
	if juggernaut_scene: pool.append(juggernaut_scene)

	for i in amount:
		var scene: PackedScene = pool.pick_random()
		if not scene:
			continue
		var enemy := scene.instantiate() as Node3D
		enemies_container.add_child(enemy)
		var pt: Vector3 = far_points[i % far_points.size()]
		enemy.global_position = pt + Vector3(randf_range(-0.8, 0.8), 0.2, randf_range(-0.8, 0.8))

func cleanup_debris_and_bullets() -> void:
	for b in get_tree().get_nodes_in_group("bullet"):
		if is_instance_valid(b):
			b.queue_free()
	if enemies_container:
		for e in enemies_container.get_children():
			if is_instance_valid(e):
				e.queue_free()
