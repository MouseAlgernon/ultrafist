extends Node3D

signal video_finished
signal door_opened

@export var slide_distance: float = 2.1											# насколько далеко разъезжаются в стороны
@export var recess_depth: float = 0.15											# насколько глубоко утопают в стену по Z

@onready var viewport: SubViewport = $VideoViewport
@onready var video_player: VideoStreamPlayer = $VideoViewport/VideoStreamPlayer
@onready var left_hinge: Node3D = $LeftHinge
@onready var right_hinge: Node3D = $RightHinge
@onready var left_mesh: MeshInstance3D = $LeftHinge/LeftPanel
@onready var right_mesh: MeshInstance3D = $RightHinge/RightPanel

var is_opened: bool = false

func _ready() -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var tex = viewport.get_texture()
	
	var mat_left = StandardMaterial3D.new()
	mat_left.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_left.albedo_texture = tex
	mat_left.uv1_scale = Vector3(0.5, 1.0, 1.0)
	mat_left.uv1_offset = Vector3(0.0, 0.0, 0.0)
	left_mesh.material_override = mat_left

	var mat_right = StandardMaterial3D.new()
	mat_right.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_right.albedo_texture = tex
	mat_right.uv1_scale = Vector3(0.5, 1.0, 1.0)
	mat_right.uv1_offset = Vector3(0.5, 0.0, 0.0)
	right_mesh.material_override = mat_right

	if video_player:
		video_player.autoplay = false
		video_player.loop = false
		video_player.finished.connect(func(): video_finished.emit())

func play_video(stream_override: VideoStream = null) -> void:					# проигрывает ролик и НЕ открывает створки
	if not video_player:
		video_finished.emit()
		return
	if stream_override:
		video_player.stream = stream_override
	if video_player.stream:
		video_player.stop()
		video_player.play()
	else:
		await get_tree().create_timer(1.0).timeout
		video_finished.emit()

func slide_open() -> void:														# утопает в стену и разъезжается в стороны
	if is_opened:
		return
	is_opened = true

	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("add_camera_shake"):
		player.add_camera_shake(0.18)

	var tween = create_tween()
	# 1. Сначала створки чуть утопают в паз стены (0.25 сек)
	tween.set_parallel(true)
	tween.tween_property(left_hinge, "position:z", left_hinge.position.z - recess_depth, 0.25)
	tween.tween_property(right_hinge, "position:z", right_hinge.position.z - recess_depth, 0.25)

	# 2. Затем разъезжаются строго влево и вправо внутрь стены (0.7 сек)
	tween.chain().set_parallel(true)
	tween.tween_property(left_hinge, "position:x", left_hinge.position.x - slide_distance, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(right_hinge, "position:x", right_hinge.position.x + slide_distance, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	await tween.finished
	if video_player:
		video_player.stop()
	door_opened.emit()
