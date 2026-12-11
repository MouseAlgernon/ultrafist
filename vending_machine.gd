extends Node3D

@onready var screen_mesh: MeshInstance3D = find_child("ScreenMesh", true, false)
@onready var viewport: SubViewport = find_child("SubViewport", true, false)

var screen_area: Area3D
var btn_combat: Button
var btn_jump: Button
var status_label: Label
var cursor: ColorRect

var is_hovered: bool = false
var last_uv_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	if not screen_mesh or not viewport:
		push_error("Внутри terminal нужны узлы ScreenMesh (MeshInstance3D) и SubViewport!")
		return

	SubViewport.UPDATE_WHEN_VISIBLE
	setup_screen_area()
	setup_screen_ui()

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = viewport.get_texture()
	screen_mesh.material_override = mat

	btn_combat.pressed.connect(func(): select_ult(0))
	btn_jump.pressed.connect(func(): select_ult(1))
	update_status()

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
	for c in viewport.get_children():
		c.queue_free()

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.08, 0.12)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 24)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vbox)

	var title := Label.new()
	title.text = "PROSTHESIS TERMINAL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.2, 0.85, 1.0))
	vbox.add_child(title)

	btn_combat = Button.new()
	btn_combat.text = "WIND BLAST (COMBAT)"
	btn_combat.custom_minimum_size = Vector2(460, 80)
	btn_combat.add_theme_font_size_override("font_size", 30)
	vbox.add_child(btn_combat)

	btn_jump = Button.new()
	btn_jump.text = "SKY THRUSTER (JUMP)"
	btn_jump.custom_minimum_size = Vector2(460, 80)
	btn_jump.add_theme_font_size_override("font_size", 30)
	vbox.add_child(btn_jump)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 28)
	status_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(status_label)

	cursor = ColorRect.new()
	cursor.size = Vector2(18, 18)
	cursor.color = Color(1.0, 0.2, 0.2)
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor.hide()
	root.add_child(cursor)

func select_ult(mode: int) -> void:
	Balance.ult_mode = mode
	update_status()

func update_status() -> void:
	if status_label:
		status_label.text = "EQUIPPED: SKY THRUSTER" if Balance.ult_mode == 1 else "EQUIPPED: WIND BLAST"

func _process(_delta: float) -> void:
	if not screen_area or not screen_mesh:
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
		cursor.show()
		var local_hit := screen_mesh.to_local(hit.position)
		var aabb := screen_mesh.get_aabb()
		var u: float = (local_hit.x - aabb.position.x) / maxf(aabb.size.x, 0.001)
		var v: float = 1.0 - ((local_hit.y - aabb.position.y) / maxf(aabb.size.y, 0.001))
		var vp_pos := Vector2(clampf(u, 0.0, 1.0) * viewport.size.x, clampf(v, 0.0, 1.0) * viewport.size.y)

		cursor.position = vp_pos - cursor.size * 0.5
		send_mouse_move(vp_pos)
		last_uv_pos = vp_pos
	else:
		if is_hovered:
			is_hovered = false
			cursor.hide()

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
