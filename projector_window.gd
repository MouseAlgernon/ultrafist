extends Node3D

signal video_finished
signal door_opened

@export var slide_distance: float = 2.1
@export var recess_depth: float = 0.15

@onready var viewport: SubViewport = $VideoViewport
@onready var video_player: VideoStreamPlayer = $VideoViewport/VideoStreamPlayer
@onready var left_hinge: Node3D = $LeftHinge
@onready var right_hinge: Node3D = $RightHinge
@onready var left_mesh: MeshInstance3D = $LeftHinge/LeftPanel
@onready var right_mesh: MeshInstance3D = $RightHinge/RightPanel

var voice_player: AudioStreamPlayer
var is_opened: bool = false
var _waiting_for_voice: bool = false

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

	voice_player = AudioStreamPlayer.new()
	add_child(voice_player)
	voice_player.finished.connect(_on_voice_finished)

	if video_player:
		video_player.autoplay = false
		video_player.loop = false
		video_player.finished.connect(_on_video_finished)

func play_video(stream_override: VideoStream = null, voice_override: AudioStream = null) -> void:
	if not video_player:
		video_finished.emit()
		return
	if stream_override:
		video_player.stream = stream_override

	if voice_override:
		_waiting_for_voice = true
		video_player.loop = true
		voice_player.stream = voice_override
		if video_player.stream:
			video_player.stop()
			video_player.play()
		voice_player.play()
	elif video_player.stream:
		_waiting_for_voice = false
		video_player.loop = false
		video_player.stop()
		video_player.play()
	else:
		await get_tree().create_timer(1.0).timeout
		video_finished.emit()

func _on_voice_finished() -> void:
	if not _waiting_for_voice:
		return
	_waiting_for_voice = false
	if video_player:
		video_player.loop = false
		video_player.stop()
	video_finished.emit()

func _on_video_finished() -> void:
	if _waiting_for_voice:
		return
	video_finished.emit()

func slide_open() -> void:
	if is_opened:
		return
	is_opened = true

	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("add_camera_shake"):
		player.add_camera_shake(0.18)

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(left_hinge, "position:z", left_hinge.position.z - recess_depth, 0.25)
	tween.tween_property(right_hinge, "position:z", right_hinge.position.z - recess_depth, 0.25)

	tween.chain().set_parallel(true)
	tween.tween_property(left_hinge, "position:x", left_hinge.position.x - slide_distance, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(right_hinge, "position:x", right_hinge.position.x + slide_distance, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	await tween.finished
	if video_player:
		video_player.stop()
	if voice_player:
		voice_player.stop()
	door_opened.emit()
