@tool
extends StaticBody3D

@export var rebuild: bool = false:
	set(value):
		if value:
			build_stairs()

@export var inner_radius: float = 5.0			# внутренний радиус (5 м)
@export var stair_width: float = 3.0			# ширина марша ступени (наружный радиус = 8 м)
@export var total_height: float = 15.0			# общая высота (15 м)
@export var turns: float = 2.0					# 2 полных витка
@export var total_steps: int = 44				# всего ступенек (по 22 на виток — минимум полигонов, шаг ~0.34 м)
@export var step_thickness: float = 0.25		# толщина плиты ступеньки
@export var step_material: Material				# ваш материал мрамора или золота

func _ready() -> void:
	if get_child_count() == 0:
		build_stairs()

func build_stairs() -> void:
	# Очищаем старые ступеньки перед пересборкой
	for c in get_children():
		c.queue_free()

	var step_height: float = total_height / float(total_steps)
	var angle_step: float = (turns * TAU) / float(total_steps)
	var center_radius: float = inner_radius + stair_width * 0.5
	# Глубина ступени с небольшим нахлестом, чтобы между ними не было щелей
	var step_depth: float = (center_radius * angle_step) * 1.25

	# Один общий BoxMesh и BoxShape3D для всех 44 ступенек (экономия памяти и Draw Calls)
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(stair_width, step_thickness, step_depth)
	if step_material:
		box_mesh.material = step_material

	var box_shape := BoxShape3D.new()
	box_shape.size = box_mesh.size

	for i in range(total_steps):
		var angle: float = i * angle_step
		var y_pos: float = (i + 0.5) * step_height
		var pos := Vector3(cos(angle) * center_radius, y_pos, sin(angle) * center_radius)

		# Визуальный меш ступеньки
		var mi := MeshInstance3D.new()
		mi.mesh = box_mesh
		mi.position = pos
		mi.rotation.y = -angle
		add_child(mi)
		if Engine.is_editor_hint():
			mi.owner = get_tree().edited_scene_root

		# Легкий BoxShape3D коллайдер (в 10 раз быстрее Trimesh в браузере)
		var col := CollisionShape3D.new()
		col.shape = box_shape
		col.position = pos
		col.rotation.y = -angle
		add_child(col)
		if Engine.is_editor_hint():
			col.owner = get_tree().edited_scene_root
