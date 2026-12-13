extends Node

@export_group("Плейлисты Музыки")
@export var bgm_menu_list: Array[AudioStream] = []
@export var bgm_combat_list: Array[AudioStream] = []

@export_group("Звуки Игрока")
@export var sfx_punch_swing: AudioStream
@export var sfx_punch_hit: AudioStream
@export var sfx_player_hurt: AudioStream
@export var sfx_steps: Array[AudioStream] = []
@export var sfx_parry: AudioStream
@export var sfx_block: AudioStream
@export var sfx_ult: AudioStream
@export var sfx_slam: AudioStream

@export_group("Звуки Врагов и Мира")
@export var sfx_enemy_hit: AudioStream
@export var sfx_enemy_die: AudioStream
@export var sfx_shoot: AudioStream
@export var sfx_coin: AudioStream
@export var sfx_lava_alarm: AudioStream

var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _music_player: AudioStreamPlayer
var _is_combat_music: bool = false
var _last_track: AudioStream = null
var _synth_cache: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		add_child(p)
		_sfx_pool.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music" if AudioServer.get_bus_index("Music") != -1 else "Master"
	# Когда текущий трек закончился — запускаем следующий из активного плейлиста!
	_music_player.finished.connect(_play_next_track)
	add_child(_music_player)

	apply_volumes()

func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(SaveData.vol_master, 0.0001)))
	AudioServer.set_bus_mute(0, SaveData.vol_master <= 0.01)

	if is_instance_valid(_music_player):
		_music_player.volume_db = linear_to_db(maxf(SaveData.vol_music, 0.0001)) - 4.0


func play_music(is_combat: bool = true) -> void:
	var pool := bgm_combat_list if is_combat else bgm_menu_list
	if pool.is_empty():
		return
	# Если уже играет музыка из этого же плейлиста — не прерываем трек
	if _music_player.playing and _is_combat_music == is_combat and (_music_player.stream in pool):
		return

	_is_combat_music = is_combat
	_play_next_track()

func _play_next_track() -> void:
	var pool := bgm_combat_list if _is_combat_music else bgm_menu_list
	if pool.is_empty():
		return

	var next_stream: AudioStream = pool.pick_random()
	# Если в плейлисте больше 1 трека — стараемся не ставить тот же трек дважды подряд
	if pool.size() > 1 and next_stream == _last_track:
		for attempt in 5:
			var candidate: AudioStream = pool.pick_random()
			if candidate != _last_track:
				next_stream = candidate
				break

	_last_track = next_stream
	_music_player.stream = next_stream
	_music_player.play()

func play(sound_name: String, pitch_var: float = 0.12, vol_db: float = 0.0) -> void:
	var stream := _get_stream(sound_name)
	if not stream:
		stream = _get_fallback_synth(sound_name)

	var p := _sfx_pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _sfx_pool.size()

	p.stream = stream
	p.volume_db = vol_db + linear_to_db(maxf(SaveData.vol_sfx, 0.0001))
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()

func _get_stream(sound_name: String) -> AudioStream:
	match sound_name:
		"swing": return sfx_punch_swing
		"hit": return sfx_punch_hit
		"hurt": return sfx_player_hurt
		"step": return sfx_steps.pick_random() if not sfx_steps.is_empty() else null
		"parry": return sfx_parry
		"block": return sfx_block
		"ult": return sfx_ult
		"slam": return sfx_slam
		"enemy_hit": return sfx_enemy_hit
		"enemy_die": return sfx_enemy_die
		"shoot": return sfx_shoot
		"coin": return sfx_coin
		"lava": return sfx_lava_alarm
	return null

func _get_fallback_synth(sound_name: String) -> AudioStreamWAV:
	if _synth_cache.has(sound_name):
		return _synth_cache[sound_name]

	var rate := 22050
	var dur := 0.12
	var freq_start := 220.0
	var freq_end := 110.0
	var noise_mix := 0.2

	match sound_name:
		"swing": dur = 0.09; freq_start = 320.0; freq_end = 90.0; noise_mix = 0.6
		"hit": dur = 0.14; freq_start = 160.0; freq_end = 45.0; noise_mix = 0.5
		"hurt": dur = 0.22; freq_start = 130.0; freq_end = 35.0; noise_mix = 0.7
		"step": dur = 0.05; freq_start = 110.0; freq_end = 60.0; noise_mix = 0.8
		"parry": dur = 0.28; freq_start = 980.0; freq_end = 1450.0; noise_mix = 0.05
		"block": dur = 0.11; freq_start = 420.0; freq_end = 280.0; noise_mix = 0.3
		"ult": dur = 0.32; freq_start = 180.0; freq_end = 520.0; noise_mix = 0.75
		"slam": dur = 0.35; freq_start = 120.0; freq_end = 28.0; noise_mix = 0.85
		"enemy_die": dur = 0.25; freq_start = 260.0; freq_end = 55.0; noise_mix = 0.4
		"shoot": dur = 0.14; freq_start = 580.0; freq_end = 140.0; noise_mix = 0.5
		"coin": dur = 0.22; freq_start = 880.0; freq_end = 1320.0; noise_mix = 0.0
		"lava": dur = 0.45; freq_start = 190.0; freq_end = 150.0; noise_mix = 0.6

	var samples := int(rate * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0

	for i in samples:
		var t := float(i) / float(samples)
		var env := (1.0 - t) * (1.0 - t)
		var freq := lerpf(freq_start, freq_end, t)
		phase += (TAU * freq) / float(rate)
		var wave := sin(phase) * (1.0 - noise_mix) + randf_range(-1.0, 1.0) * noise_mix
		var val := int(clampf(wave * env * 0.65, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, val)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	_synth_cache[sound_name] = wav
	return wav
