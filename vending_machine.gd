extends Node3D

## Сцена UI экрана (terminal_ui.tscn). Поправь путь, если файл лежит в другой папке,
## либо назначь сцену в инспекторе.
@export var ui_scene: PackedScene = preload("res://terminal_ui.tscn")

@onready var screen_mesh: MeshInstance3D = find_child("ScreenMesh", true, false)
@onready var viewport: SubViewport = find_child("SubViewport", true, false)

var screen_area: Area3D
var ui: Control

var is_hovered: bool = false
var last_uv_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	if not screen_mesh or not viewport:
		push_error("Внутри terminal нужны узлы ScreenMesh (MeshInstance3D) и SubViewport!")
		return

	setup_screen_area()
	setup_screen_ui()

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = viewport.get_texture()
	screen_mesh.material_override = mat


func setup_screen_area() -> void:
	screen_area = find_child("ScreenArea", true, false) as Area3D
	if not screen_area:
		screen_area = Area3D.new()
		screen_area.name = "ScreenArea"
		screen_mesh.add_child(screen_area)

		var aabb := screen_mesh.get_aabb()
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(maxf(aabb.size.x, 0.1), maxf(aabb.size.y, 0.1), maxf(aabb.size.z, 0.1))
		col.shape = box
		col.position = aabb.get_center()
		screen_area.add_child(col)

	screen_area.add_to_group("terminal_screen")


func setup_screen_ui() -> void:
	viewport.size = Vector2i(800, 600)

	for c in viewport.get_children():
		c.queue_free()

	ui = ui_scene.instantiate()
	viewport.add_child(ui)


func _process(_delta: float) -> void:
	if not screen_area or not screen_mesh or not ui:
		return
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return

	var space := get_world_3d().direct_space_state
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 5.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var hit := space.intersect_ray(query)
	if hit and hit.collider == screen_area:
		is_hovered = true
		var local_hit := screen_mesh.to_local(hit.position)
		var aabb := screen_mesh.get_aabb()
		var u: float = (local_hit.x - aabb.position.x) / maxf(aabb.size.x, 0.001)
		var v: float = 1.0 - ((local_hit.y - aabb.position.y) / maxf(aabb.size.y, 0.001))
		var vp_pos := Vector2(clampf(u, 0.0, 1.0) * viewport.size.x, clampf(v, 0.0, 1.0) * viewport.size.y)

		ui.show_cursor_at(vp_pos)
		send_mouse_move(vp_pos)
		last_uv_pos = vp_pos
	elif is_hovered:
		is_hovered = false
		ui.hide_cursor()


func send_mouse_move(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	viewport.push_input(ev)


func _input(event: InputEvent) -> void:
	if not is_hovered:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = event.pressed
		ev.position = last_uv_pos
		ev.global_position = last_uv_pos
		viewport.push_input(ev)
		get_viewport().set_input_as_handled()
