extends Area3D

var speed: float = 32.0
var damage: int = 21
var pressure_cost: float = 1.5
var direction: Vector3 = Vector3.FORWARD
var shooter: Node3D = null														# кто выпустил этот снаряд

enum State { FLYING, CAUGHT, RELEASED, PARRIED }
var state = State.FLYING

@onready var mesh: MeshInstance3D = get_node_or_null("projectile_model/Projectile")
var current_shield: Area3D = null

func _ready() -> void:
	speed = Balance.bullet_speed
	damage = Balance.bullet_damage
	pressure_cost = Balance.bullet_pressure
	await get_tree().create_timer(5.0).timeout
	queue_free()
	
func setup_bullet(new_speed: float, new_dmg: int, new_pressure: float, head_col: Color, tail_col: Color) -> void:
	speed = new_speed
	damage = new_dmg
	pressure_cost = new_pressure
	set_bullet_color(head_col, tail_col)
func _physics_process(delta: float) -> void:
	if state == State.CAUGHT:
		if not is_instance_valid(current_shield):
			release_from_shield()
			return
		var shape = current_shield.get_node_or_null("CollisionShape3D")
		var shield_off = shape and shape.disabled
		if shield_off or global_position.distance_to(current_shield.global_position) > 1.6:
			release_from_shield()
		return

	# Самонаведение на врага-стрелка после парирования!
	if state == State.PARRIED and is_instance_valid(shooter):
		var target_pos = shooter.global_position + Vector3.UP * 1.0
		direction = (target_pos - global_position).normalized()

	var next_pos = global_position + direction * speed * delta
	var space = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position, next_pos)
	query.collision_mask = 0xFFFFFFFF
	query.collide_with_areas = (state == State.FLYING)
	query.collide_with_bodies = true
	query.hit_from_inside = false
	
	var hit = space.intersect_ray(query)
	if hit:
		var col = hit.collider
		if col is Area3D and col.name == "ShieldArea" and state == State.FLYING:
			global_position = hit.position
			var player = col.get_parent().get_parent()
			if player and player.has_method("on_shield_hit_bullet"):
				player.on_shield_hit_bullet(self, col)
			return
		elif col is Area3D:
			pass
		elif (state == State.FLYING or state == State.RELEASED) and col.is_in_group("enemy"):
			pass
		elif state == State.PARRIED and col.is_in_group("player"):
			pass
		else:
			apply_hit(col)
			return

	global_position = next_pos
	if direction.length() > 0.01:
		look_at(global_position + direction, Vector3.UP)

func catch_on_shield(shield: Area3D) -> void:
	state = State.CAUGHT
	current_shield = shield

func release_from_shield() -> void:
	if state != State.CAUGHT and state != State.FLYING:
		return
	state = State.RELEASED
	current_shield = null
	damage = max(1, int(damage * Balance.released_bullet_dmg_mult))
	set_bullet_color(Color(1.0, 0.5, 0.1), Color(0.6, 0.2, 0.0))

func parry(fallback_dir: Vector3) -> void:										# идеальное парирование в стрелка
	state = State.PARRIED
	current_shield = null
	speed *= Balance.parry_speed_mult
	
	# Если стрелок жив — летим прямо в него, иначе по направлению взгляда
	if is_instance_valid(shooter):
		direction = ((shooter.global_position + Vector3.UP * 1.0) - global_position).normalized()
	else:
		direction = fallback_dir
		
	set_bullet_color(Balance.parry_head_color, Balance.parry_tail_color)		# ярко-голубой/белый цвет

func set_bullet_color(head_col: Color, tail_col: Color) -> void:				# смена цвета для любого типа материала
	if not mesh:
		# Если узел меша называется иначе — ищем первый MeshInstance3D внутри модели
		mesh = find_child("*", true, false) as MeshInstance3D
	if mesh:
		var mat = mesh.get_active_material(0)
		if mat:
			mat = mat.duplicate()												# клонируем, чтобы не перекрасить все пули
			mesh.material_override = mat
			if mat is ShaderMaterial:
				mat.set_shader_parameter("head_color", head_col)
				mat.set_shader_parameter("tail_color", tail_col)
			elif mat is StandardMaterial3D:
				mat.albedo_color = tail_col
				mat.emission = head_col

func apply_hit(col: Object) -> void:
	if state == State.PARRIED and col.is_in_group("enemy"):
		if col.has_method("take_damage"):
			var dmg = Balance.parry_boss_damage if ("is_boss" in col and col.is_boss) else 99999
			col.take_damage(dmg)
		queue_free()
	elif (state == State.FLYING or state == State.RELEASED) and col.is_in_group("player"):
		if col.has_method("take_damage"):
			col.take_damage(damage)
		queue_free()
	else:
		queue_free()
