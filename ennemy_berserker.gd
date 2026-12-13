class_name EnemyBerserker
extends EnemyBase

var _step_timer: float = 0.0
var _step_player: AudioStreamPlayer3D

func _ready() -> void:
	enemy_type = EnemyType.RUNNER
	can_move = true
	can_melee = true
	can_shoot = false

	melee_cooldown = 0.6
	hp_multiplier = 0.33
	speed_multiplier = 1.33
	run_anim_speed_scale = 2.0
	damage_multiplier = 3
	custom_run_anim = "cwarling"

	body_tint = Color(0.814, 0.006, 0.0, 1.0)
	glow_color = Color(1.0, 0.173, 0.051, 1.0)
	glow_energy = 1.8
	roughness_val = 0.3
	visual_scale = Vector3(0.88, 0.92, 0.88)

	super._ready()
	_setup_berserker_steps()

func _setup_berserker_steps() -> void:
	_step_player = AudioStreamPlayer3D.new()
	_step_player.max_distance = 30.0 
	_step_player.unit_size = 7.0     
	_step_player.volume_db = 2.5     
	_step_player.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"

	if not AudioManager.sfx_steps.is_empty():
		_step_player.stream = AudioManager.sfx_steps.pick_random()
	else:
		_step_player.stream = AudioManager._get_fallback_synth("step")
	add_child(_step_player)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		return

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 3.0:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.13
			if is_instance_valid(_step_player):
				if not AudioManager.sfx_steps.is_empty():
					_step_player.stream = AudioManager.sfx_steps.pick_random()
				_step_player.pitch_scale = randf_range(1.4, 1.7)
				_step_player.play()

	else:
		_step_timer = 0.05
