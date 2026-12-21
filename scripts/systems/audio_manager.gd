class_name AudioManager
extends Node

## Manages engine audio, menu/garage music, world ambience, countdown,
## achievement fanfare, and SFX with separate music/SFX volumes and anti-clipping cooldowns.

enum AudioContext {
	MENU,
	GARAGE,
	GAMEPLAY,
}

var is_muted: bool = false
var music_volume: float = 0.80
var sfx_volume: float = 0.90

var _context: int = AudioContext.MENU

var _music_player: AudioStreamPlayer
var _engine_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _sfx_crash: AudioStreamPlayer
var _sfx_near_miss: AudioStreamPlayer
var _sfx_scrape: AudioStreamPlayer
var _sfx_ui: AudioStreamPlayer
var _sfx_coin: AudioStreamPlayer
var _sfx_nitro: AudioStreamPlayer
var _sfx_obstacle: AudioStreamPlayer
var _sfx_mission: AudioStreamPlayer
var _sfx_ramp: AudioStreamPlayer
var _sfx_warning: AudioStreamPlayer
var _sfx_countdown_beep: AudioStreamPlayer
var _sfx_countdown_go: AudioStreamPlayer
var _sfx_achievement: AudioStreamPlayer

var _base_volumes: Dictionary = {}
var _ambient_cache: Dictionary = {}
var _current_ambient_path: String = ""
var _weather_intensity: float = 0.35
var _sfx_cooldowns: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_players()
	set_audio_context(AudioContext.MENU)


func _setup_players() -> void:
	_music_player = _make_player("res://assets/audio/menu_music.wav", -12.0, true)
	_engine_player = _make_player("res://assets/audio/engine_loop.wav", -14.0, true)
	_ambient_player = _make_player("", -18.0, true)

	_sfx_crash = _make_player("res://assets/audio/crash_impact.wav", -4.0, false)
	_sfx_near_miss = _make_player("res://assets/audio/near_miss_whoosh.wav", -6.0, false)
	_sfx_scrape = _make_player("res://assets/audio/guardrail_scrape.wav", -8.0, false)
	_sfx_ui = _make_player("res://assets/audio/ui_click.wav", -9.0, false)
	_sfx_coin = _make_player("res://assets/audio/coin_collect.wav", -7.0, false)
	_sfx_nitro = _make_player("res://assets/audio/nitro_boost.wav", -5.0, false)
	_sfx_obstacle = _make_player("res://assets/audio/obstacle_hit.wav", -6.0, false)
	_sfx_mission = _make_player("res://assets/audio/mission_complete.wav", -5.0, false)
	_sfx_ramp = _make_player("res://assets/audio/ramp_jump.wav", -6.0, false)
	_sfx_warning = _make_player("res://assets/audio/event_warning.wav", -9.0, false)
	_sfx_countdown_beep = _make_player("res://assets/audio/countdown_beep.wav", -5.0, false)
	_sfx_countdown_go = _make_player("res://assets/audio/countdown_go.wav", -4.0, false)
	_sfx_achievement = _make_player("res://assets/audio/achievement_unlock.wav", -4.0, false)
	_sfx_horn = _make_horn_player()


var _sfx_horn: AudioStreamPlayer = null


func _make_horn_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = -6.0
	add_child(p)
	_base_volumes[p.get_instance_id()] = -6.0
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var count: int = 4410
	var buf := PackedByteArray()
	buf.resize(count)
	for i in range(count):
		var t: float = float(i) / 22050.0
		var sig: float = 0.5 * sin(TAU * 420.0 * t) + 0.5 * sin(TAU * 525.0 * t)
		buf[i] = clampi(int(roundf(sig * 72.0)) + 128, 0, 255)
	wav.data = buf
	wav.loop_begin = 0
	wav.loop_end = count
	p.stream = wav
	return p


func start_horn() -> void:
	if is_muted or sfx_volume <= 0.01 or _sfx_horn == null:
		return
	if not _sfx_horn.playing:
		_sfx_horn.play()


func stop_horn() -> void:
	if _sfx_horn != null and _sfx_horn.playing:
		_sfx_horn.stop()


func _make_player(path: String, vol_db: float, loop_wav: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = vol_db
	add_child(p)
	_base_volumes[p.get_instance_id()] = vol_db
	if not path.is_empty() and ResourceLoader.exists(path):
		p.stream = _load_wav(path, loop_wav)
	return p


func _load_wav(path: String, loop_wav: bool) -> AudioStream:
	var stream: Resource = load(path)
	if loop_wav and stream is AudioStreamWAV:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		var sample_count: int = int(wav.get_length() * float(wav.mix_rate))
		if sample_count > 1:
			wav.loop_end = sample_count
		else:
			wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
		return wav
	elif stream is AudioStream:
		return stream as AudioStream
	return null


func apply_settings(music_vol: float, sfx_vol: float, muted: bool) -> void:
	music_volume = clampf(music_vol, 0.0, 1.0)
	sfx_volume = clampf(sfx_vol, 0.0, 1.0)
	is_muted = muted
	_refresh_music_and_ambient()


func set_muted(muted: bool) -> void:
	is_muted = muted
	_refresh_music_and_ambient()


func set_audio_context(ctx: int) -> void:
	_context = ctx
	_refresh_music_and_ambient()


func _refresh_music_and_ambient() -> void:
	if _music_player == null or _ambient_player == null:
		return
	if is_muted:
		stop_engine()
		if _music_player.playing:
			_music_player.stop()
		if _ambient_player.playing:
			_ambient_player.stop()
		return

	# Music handling (menu & garage)
	var play_music: bool = (_context == AudioContext.MENU or _context == AudioContext.GARAGE)
	if play_music and music_volume > 0.01 and _music_player.stream != null:
		var ctx_offset: float = -5.5 if _context == AudioContext.GARAGE else 0.0
		_music_player.volume_db = -12.0 + _vol_to_db(music_volume) + ctx_offset
		if not _music_player.playing:
			_music_player.play()
	else:
		if _music_player.playing:
			_music_player.stop()

	# Ambient handling (menu preview or gameplay)
	if not _current_ambient_path.is_empty() and _ambient_player.stream != null and sfx_volume > 0.01:
		var amb_offset: float = -4.0 if _context != AudioContext.GAMEPLAY else 0.0
		_ambient_player.volume_db = lerpf(-22.0, -14.0, _weather_intensity) + _vol_to_db(sfx_volume) + amb_offset
		if not _ambient_player.playing:
			_ambient_player.play()
	elif _ambient_player.playing:
		_ambient_player.stop()


func set_environment_ambient(audio_path: String) -> void:
	if audio_path == _current_ambient_path:
		_refresh_music_and_ambient()
		return
	_current_ambient_path = audio_path
	_ambient_player.stop()
	if audio_path.is_empty() or not ResourceLoader.exists(audio_path):
		_ambient_player.stream = null
		return
	if not _ambient_cache.has(audio_path):
		_ambient_cache[audio_path] = _load_wav(audio_path, true)
	_ambient_player.stream = _ambient_cache[audio_path]
	_refresh_music_and_ambient()


func set_weather_ambient_intensity(intensity: float) -> void:
	_weather_intensity = clampf(intensity, 0.0, 1.0)
	_refresh_music_and_ambient()


func start_engine() -> void:
	if is_muted or sfx_volume <= 0.01 or _engine_player == null or _engine_player.stream == null:
		return
	if not _engine_player.playing:
		_engine_player.play()


func stop_engine() -> void:
	if _engine_player != null and _engine_player.playing:
		_engine_player.stop()


func update_engine(speed_norm: float, throttle: float, is_active: bool, is_nitro: bool = false) -> void:
	if _engine_player == null:
		return
	if is_muted or sfx_volume <= 0.01 or not is_active or get_tree().paused:
		if _engine_player.playing:
			_engine_player.volume_db = -45.0
		return

	if not _engine_player.playing and _engine_player.stream != null:
		_engine_player.play()

	var nitro_pitch: float = 0.22 if is_nitro else 0.0
	var target_pitch: float = lerpf(0.80, 1.72, speed_norm) + throttle * 0.14 + nitro_pitch
	var target_vol: float = lerpf(-16.0, -7.5, speed_norm) + throttle * 1.5 + (2.0 if is_nitro else 0.0) + _vol_to_db(sfx_volume)
	_engine_player.pitch_scale = lerpf(_engine_player.pitch_scale, target_pitch, 0.15)
	_engine_player.volume_db = lerpf(_engine_player.volume_db, target_vol, 0.15)


func _play_sfx(player: AudioStreamPlayer, key: String, pitch_min: float, pitch_max: float, cooldown_sec: float = 0.05) -> void:
	if is_muted or sfx_volume <= 0.01 or player == null or player.stream == null:
		return
	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	var last_sec: float = float(_sfx_cooldowns.get(key, -10.0))
	if now_sec - last_sec < cooldown_sec:
		return
	_sfx_cooldowns[key] = now_sec
	var base_db: float = float(_base_volumes.get(player.get_instance_id(), -6.0))
	player.volume_db = base_db + _vol_to_db(sfx_volume)
	player.pitch_scale = randf_range(pitch_min, pitch_max)
	player.play()


func _vol_to_db(linear_val: float) -> float:
	if linear_val <= 0.005:
		return -48.0
	return clampf(linear_to_db(linear_val), -42.0, 0.0)


func play_crash() -> void:
	stop_engine()
	_play_sfx(_sfx_crash, "crash", 0.94, 1.06, 0.20)


func play_near_miss(combo: int = 1) -> void:
	var p: float = 0.96 + float(mini(combo, 5) - 1) * 0.08
	_play_sfx(_sfx_near_miss, "nearmiss", p, p + 0.02, 0.12)


func play_scrape() -> void:
	_play_sfx(_sfx_scrape, "scrape", 0.92, 1.08, 0.22)


func play_ui_click() -> void:
	_play_sfx(_sfx_ui, "ui", 0.98, 1.04, 0.04)


func play_coin() -> void:
	_play_sfx(_sfx_coin, "coin", 0.96, 1.08, 0.055)


func play_nitro() -> void:
	_play_sfx(_sfx_nitro, "nitro", 0.97, 1.03, 0.25)


func play_obstacle_hit() -> void:
	_play_sfx(_sfx_obstacle, "obstacle", 0.92, 1.08, 0.15)


func play_mission_complete() -> void:
	_play_sfx(_sfx_mission, "mission", 1.0, 1.0, 0.25)


func play_ramp_jump() -> void:
	_play_sfx(_sfx_ramp, "ramp", 0.96, 1.04, 0.25)


func play_event_warning() -> void:
	_play_sfx(_sfx_warning, "warning", 1.0, 1.0, 0.40)


func play_countdown_beep() -> void:
	_play_sfx(_sfx_countdown_beep, "cd_beep", 1.0, 1.0, 0.10)


func play_countdown_go() -> void:
	_play_sfx(_sfx_countdown_go, "cd_go", 1.0, 1.0, 0.10)


func play_achievement() -> void:
	_play_sfx(_sfx_achievement, "achieve", 1.0, 1.0, 0.30)
