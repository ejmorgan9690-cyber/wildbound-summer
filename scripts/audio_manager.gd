extends Node

# Autoload singleton: AudioManager
# Complete procedural RPG audio & music synthesizer faithfully ported from Wildbound's
# 2D WebAudio sound.ts (22 SFX) & music.ts (6 full-arrangement looping RPG themes)!
# Renders crisp 16-bit mono PCM AudioStreamWAV buffers with zero external audio files needed.

const MIX_RATE := 22050
const SFX_VOICE_COUNT := 10

var sfx_enabled: bool = true
var music_enabled: bool = true
var master_volume_db: float = -4.0
var music_volume_db: float = -13.6
var sfx_volume_db: float = -5.5

var _sfx_cache: Dictionary = {}
var _bgm_cache: Dictionary = {}
var _sfx_voices: Array[AudioStreamPlayer] = []
var _sfx_voice_idx: int = 0
var _bgm_player: AudioStreamPlayer = null
var _bgm_player_b: AudioStreamPlayer = null
var _bgm_active_idx: int = 0
var _bgm_tween: Tween = null
var _bgm_loop_fading: bool = false
var _bgm_xfade_t: float = 0.0
var _bgm_xfade_dur: float = 1.6
var _bgm_xfade_out: AudioStreamPlayer = null
var _bgm_xfade_in: AudioStreamPlayer = null
var _bgm_end_fade_out: bool = false
var _bgm_end_pause_t: float = 0.0
var _bgm_fade_in_t: float = 0.0
var _bgm_fade_in_dur: float = 1.2
var _bgm_playlist_idx: Dictionary = {} # track_name -> current index in multi-track playlist
var _footstep_var_idx: int = 0
var disabled_village_tracks: Dictionary = {} # filename -> true when muted/grayed-out by player
var village_music_shuffle: bool = false
const BGM_END_FADE_OUT_S := 2.6
const BGM_END_BREATH_S := 1.8
const BGM_NEXT_FADE_IN_S := 2.0
const BGM_PLAYLIST_PATHS: Dictionary = {
	"village": [
		"res://assets/audio/music/bgm-village-bard-10.mp3",
		"res://assets/audio/music/bgm-village-bard-11.mp3",
		"res://assets/audio/music/bgm-village-bard-12.mp3",
		"res://assets/audio/music/bgm-village-bard-13.mp3",
		"res://assets/audio/music/bgm-village-bard-14.mp3",
		"res://assets/audio/music/bgm-village-bard-15.mp3",
		"res://assets/audio/music/bgm-village-bard-16.mp3",
		"res://assets/audio/music/bgm-village-bard-17.mp3",
		"res://assets/audio/music/bgm-village-bard-4.mp3",
		"res://assets/audio/music/bgm-village-bard-5.mp3",
		"res://assets/audio/music/bgm-village-bard-6.mp3",
		"res://assets/audio/music/bgm-village-bard-7.mp3",
		"res://assets/audio/music/bgm-village-bard-8.mp3",
		"res://assets/audio/music/bgm-village-bard-9.mp3",
		"res://assets/audio/music/bgm-village-bard-1.mp3",
		"res://assets/audio/music/bgm-village-bard-2.mp3",
		"res://assets/audio/music/bgm-village-bard-3.mp3",
		"res://assets/audio/music/bgm-village-cozy-2.mp3",
		"res://assets/audio/music/bgm-village-cozy-3.mp3",
		"res://assets/audio/music/bgm-village-cozy-5.mp3",
	],
}
const BGM_MP3_PATHS: Dictionary = {
	"village": "res://assets/audio/music/bgm-village-bard-1.mp3",
	"route": "res://assets/audio/music/bgm-route.mp3",
	"mystic": "res://assets/audio/music/bgm-mystic.mp3",
	"hearth_cabin": "res://assets/audio/music/bgm-hearth-cabin.mp3",
	"rift_omen": "res://assets/audio/music/bgm-rift-omen.mp3",
	"heroic_stand": "res://assets/audio/music/bgm-heroic-stand.mp3",
	"wonder_aftermath": "res://assets/audio/music/bgm-wonder-aftermath.mp3",
	"battle_wild": "res://assets/audio/music/bgm-battle-wild.mp3",
	"battle_trainer": "res://assets/audio/music/bgm-battle-trainer.mp3",
}
var _rain_player: AudioStreamPlayer = null
var _rain_stream_light: AudioStreamWAV = null
var _rain_stream_heavy: AudioStreamWAV = null
var _water_amb_player: AudioStreamPlayer = null
var _fire_amb_player: AudioStreamPlayer = null
var _cricket_amb_player: AudioStreamPlayer = null
var _water_amb_stream: AudioStreamWAV = null
var _fire_amb_stream: AudioStreamWAV = null
var _cricket_amb_stream: AudioStreamWAV = null
var _current_rain_mode: String = "clear"
var _weather_indoor: bool = false
var _current_track: String = ""
var _overworld_track_memory: String = "village"
var cutscene_active: bool = false
var _noise_seed: int = 48271

const AUDIO_CFG_PATH := "user://audio_settings.cfg"

func _load_audio_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(AUDIO_CFG_PATH) == OK:
		music_enabled = bool(cfg.get_value("audio", "music_enabled", true))
		sfx_enabled = bool(cfg.get_value("audio", "sfx_enabled", true))
		village_music_shuffle = bool(cfg.get_value("audio", "village_music_shuffle", false))
		disabled_village_tracks.clear()
		var raw_dis: Variant = cfg.get_value("audio", "disabled_village_tracks", [])
		if raw_dis is Array:
			for fn in (raw_dis as Array):
				var s := str(fn)
				if not s.is_empty():
					disabled_village_tracks[s] = true

func _save_audio_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_enabled", music_enabled)
	cfg.set_value("audio", "sfx_enabled", sfx_enabled)
	cfg.set_value("audio", "village_music_shuffle", village_music_shuffle)
	var dis_arr: Array[String] = []
	for k in disabled_village_tracks.keys():
		if bool(disabled_village_tracks[k]):
			dis_arr.append(str(k))
	cfg.set_value("audio", "disabled_village_tracks", dis_arr)
	cfg.save(AUDIO_CFG_PATH)

func _ready() -> void:
	_load_audio_settings()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	_bgm_player.volume_db = music_volume_db
	add_child(_bgm_player)

	_bgm_player_b = AudioStreamPlayer.new()
	_bgm_player_b.name = "BGMPlayerB"
	_bgm_player_b.volume_db = -48.0
	add_child(_bgm_player_b)

	_rain_player = AudioStreamPlayer.new()
	_rain_player.name = "AmbientRainPlayer"
	_rain_player.volume_db = -18.0
	add_child(_rain_player)

	_water_amb_player = AudioStreamPlayer.new()
	_water_amb_player.name = "AmbientWaterPlayer"
	_water_amb_player.volume_db = -48.0
	add_child(_water_amb_player)

	_fire_amb_player = AudioStreamPlayer.new()
	_fire_amb_player.name = "AmbientFirePlayer"
	_fire_amb_player.volume_db = -48.0
	add_child(_fire_amb_player)

	_cricket_amb_player = AudioStreamPlayer.new()
	_cricket_amb_player.name = "AmbientCricketPlayer"
	_cricket_amb_player.volume_db = -48.0
	add_child(_cricket_amb_player)

	for i in range(SFX_VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.name = "SFXVoice_%d" % i
		p.volume_db = sfx_volume_db
		add_child(p)
		_sfx_voices.append(p)

# ==============================================================================
# PUBLIC CONTROLS (MUTE / TRACK SWITCHING)
# ==============================================================================
func toggle_music() -> bool:
	music_enabled = not music_enabled
	_save_audio_settings()
	if not music_enabled:
		if _bgm_tween != null and _bgm_tween.is_valid():
			_bgm_tween.kill()
		_bgm_loop_fading = false
		if _bgm_player:
			_bgm_player.stop()
		if _bgm_player_b:
			_bgm_player_b.stop()
	elif not _current_track.is_empty():
		var t := _current_track
		_current_track = ""
		play_music(t)
	return music_enabled

func toggle_sfx() -> bool:
	sfx_enabled = not sfx_enabled
	_save_audio_settings()
	if not sfx_enabled:
		if _rain_player != null:
			_rain_player.stop()
		for ap in [_water_amb_player, _fire_amb_player, _cricket_amb_player]:
			if ap != null:
				(ap as AudioStreamPlayer).stop()
	elif sfx_enabled:
		if _current_rain_mode != "clear":
			var rm := _current_rain_mode
			_current_rain_mode = ""
			set_weather_audio(rm, _weather_indoor)
		confirm()
	return sfx_enabled

func set_cutscene_mode(active: bool) -> void:
	cutscene_active = active
	if active:
		if _rain_player != null and _rain_player.playing:
			_rain_player.stop()
		for ap in [_water_amb_player, _fire_amb_player, _cricket_amb_player]:
			if ap != null and (ap as AudioStreamPlayer).playing:
				(ap as AudioStreamPlayer).stop()
	else:
		if sfx_enabled and _current_rain_mode != "clear":
			var rm := _current_rain_mode
			_current_rain_mode = ""
			set_weather_audio(rm, _weather_indoor)

func set_weather_audio(weather_mode: String, indoor: bool = false) -> void:
	_weather_indoor = indoor
	if _rain_player == null:
		return
	var target_mode := weather_mode if weather_mode in ["light_rain", "heavy_rain"] else "clear"
	if target_mode == "clear" or not sfx_enabled or cutscene_active:
		_current_rain_mode = target_mode
		if _rain_player.playing:
			_rain_player.stop()
		return
	var target_db := (-19.5 if target_mode == "light_rain" else -12.5) + (-9.5 if indoor else 0.0)
	_rain_player.volume_db = target_db
	if _current_rain_mode != target_mode or not _rain_player.playing:
		_current_rain_mode = target_mode
		var stream := _get_rain_loop_stream(target_mode == "heavy_rain")
		_rain_player.stream = stream
		_rain_player.play()

func _get_rain_loop_stream(heavy: bool) -> AudioStreamWAV:
	if heavy and _rain_stream_heavy != null:
		return _rain_stream_heavy
	if not heavy and _rain_stream_light != null:
		return _rain_stream_light
	var dur := 2.6
	var n := int(dur * float(MIX_RATE))
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var lp_s := 0.0
	var lp_s2 := 0.0
	var lp_a := 0.24 if heavy else 0.14
	var gain := 0.24 if heavy else 0.13
	for i in range(n):
		var raw := _next_noise()
		lp_s += (raw - lp_s) * lp_a
		lp_s2 += (lp_s - lp_s2) * (lp_a * 0.75)
		# Gentle crossfade at loop endpoints for seamless zero-click ambient rainfall!
		var edge := 1.0
		if i < 600:
			edge = float(i) / 600.0
		elif i > n - 600:
			edge = float(n - i) / 600.0
		var v := clampf((lp_s * 0.55 + lp_s2 * 0.45) * gain * edge, -0.95, 0.95)
		var sv := int(round(v * 32767.0))
		pcm[i * 2] = sv & 0xFF
		pcm[i * 2 + 1] = (sv >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 600
	wav.loop_end = n - 600
	wav.data = pcm
	if heavy:
		_rain_stream_heavy = wav
	else:
		_rain_stream_light = wav
	return wav

func distant_thunder() -> void:
	if cutscene_active:
		return
	_play_cached_sfx("distant_thunder", func():
		return _build_sfx_mix([
			{"kind": "noise", "dur": 1.65, "delay": 0.0,  "vol": 0.34, "lp": 0.038},
			{"kind": "tone",  "f0": 72.0, "f1": 34.0, "dur": 1.40, "delay": 0.04, "wave": "sine", "vol": 0.28},
			{"kind": "noise", "dur": 1.15, "delay": 0.42, "vol": 0.24, "lp": 0.028},
		])
	)

func update_ambient_soundscapes(water_prox: float, fire_prox: float, is_night: bool, is_raining: bool, indoor: bool = false, paused: bool = false) -> void:
	var mute_all := (not sfx_enabled) or paused or cutscene_active
	_drive_amb_bed(_water_amb_player, _get_water_loop_stream(), clampf(water_prox, 0.0, 1.0) * (0.28 if indoor else 1.0), -20.5, mute_all)
	_drive_amb_bed(_fire_amb_player, _get_fire_loop_stream(), clampf(fire_prox, 0.0, 1.0) * (0.25 if indoor else 1.0), -18.0, mute_all)
	var cricket_w := (0.35 if is_raining else 1.0) if (is_night and not indoor) else 0.0
	_drive_amb_bed(_cricket_amb_player, _get_cricket_loop_stream(), cricket_w, -24.5, mute_all)

func _drive_amb_bed(pl: AudioStreamPlayer, stream: AudioStreamWAV, weight: float, max_db: float, muted: bool) -> void:
	if pl == null:
		return
	if muted or weight <= 0.025:
		if pl.playing:
			pl.stop()
		return
	var target_db := lerpf(-44.0, max_db, clampf(weight, 0.0, 1.0))
	pl.volume_db = target_db
	if not pl.playing:
		pl.stream = stream
		pl.play()

func _get_water_loop_stream() -> AudioStreamWAV:
	if _water_amb_stream != null:
		return _water_amb_stream
	var dur := 3.2
	var n := int(dur * float(MIX_RATE))
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var lp1 := 0.0
	var lp2 := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		var raw := _next_noise()
		lp1 += (raw - lp1) * 0.075
		lp2 += (lp1 - lp2) * 0.045
		var swell := 0.72 + 0.28 * sin(TAU * t / dur * 2.0)
		var edge := 1.0
		if i < 700:
			edge = float(i) / 700.0
		elif i > n - 700:
			edge = float(n - i) / 700.0
		var v := clampf((lp1 * 0.45 + lp2 * 0.55) * 0.26 * swell * edge, -0.95, 0.95)
		var sv := int(round(v * 32767.0))
		pcm[i * 2] = sv & 0xFF
		pcm[i * 2 + 1] = (sv >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 700
	wav.loop_end = n - 700
	wav.data = pcm
	_water_amb_stream = wav
	return wav

func _get_fire_loop_stream() -> AudioStreamWAV:
	if _fire_amb_stream != null:
		return _fire_amb_stream
	var dur := 2.8
	var n := int(dur * float(MIX_RATE))
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var lp := 0.0
	var pop_env := 0.0
	for i in range(n):
		var raw := _next_noise()
		lp += (raw - lp) * 0.042
		if absf(raw) > 0.9965:
			pop_env = 0.55
		else:
			pop_env *= 0.985
		var edge := 1.0
		if i < 600:
			edge = float(i) / 600.0
		elif i > n - 600:
			edge = float(n - i) / 600.0
		var v := clampf((lp * 0.24 + raw * pop_env * 0.16) * edge, -0.95, 0.95)
		var sv := int(round(v * 32767.0))
		pcm[i * 2] = sv & 0xFF
		pcm[i * 2 + 1] = (sv >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 600
	wav.loop_end = n - 600
	wav.data = pcm
	_fire_amb_stream = wav
	return wav

func _get_cricket_loop_stream() -> AudioStreamWAV:
	if _cricket_amb_stream != null:
		return _cricket_amb_stream
	var dur := 3.0
	var n := int(dur * float(MIX_RATE))
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		# Gentle soft evening cricket chirps (2 quiet offset pulses per 3s loop)
		var env1 := pow(maxf(0.0, sin(TAU * t / 1.5)), 8.0) * (0.5 + 0.5 * sin(TAU * t * 28.0))
		var env2 := pow(maxf(0.0, sin(TAU * (t + 0.55) / 1.5)), 10.0) * (0.5 + 0.5 * sin(TAU * t * 32.0))
		var tone := sin(TAU * 4120.0 * t) * env1 * 0.065 + sin(TAU * 4480.0 * t) * env2 * 0.045
		var edge := 1.0
		if i < 500:
			edge = float(i) / 500.0
		elif i > n - 500:
			edge = float(n - i) / 500.0
		var v := clampf(tone * edge, -0.95, 0.95)
		var sv := int(round(v * 32767.0))
		pcm[i * 2] = sv & 0xFF
		pcm[i * 2 + 1] = (sv >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 500
	wav.loop_end = n - 500
	wav.data = pcm
	_cricket_amb_stream = wav
	return wav

func wood_chop_soft() -> void:
	if cutscene_active:
		return
	_play_cached_sfx("wood_chop_soft", func():
		return _build_sfx_mix([
			{"kind": "tone", "f0": 175.0, "f1": 72.0, "dur": 0.09, "delay": 0.0, "wave": "triangle", "vol": 0.22},
			{"kind": "noise", "dur": 0.055, "delay": 0.004, "vol": 0.14, "lp": 0.26},
		])
	)

func puddle_step() -> void:
	footstep("wet", false)

func footstep(surface: String = "grass", is_sprinting: bool = false) -> void:
	if cutscene_active or not sfx_enabled or _sfx_voices.is_empty():
		return
	var v_idx := _footstep_var_idx % 4
	_footstep_var_idx += 1
	var key := "fstep_%s_%d" % [surface, v_idx]
	var stream: AudioStreamWAV = _sfx_cache.get(key, null)
	if stream == null:
		stream = _build_organic_footstep_wav(surface, v_idx)
		if stream != null:
			_sfx_cache[key] = stream
	if stream == null:
		return
	var voice := _sfx_voices[_sfx_voice_idx % _sfx_voices.size()]
	_sfx_voice_idx += 1
	voice.stream = stream
	voice.pitch_scale = randf_range(0.94, 1.06)
	# Subtle, cozy, non-intrusive footfall bed — quiet when walking, slightly firmer when sprinting
	var base_off := -8.8 if is_sprinting else -12.4
	if surface == "wet":
		base_off -= 1.2
	elif surface == "grass":
		base_off -= 1.4
	voice.volume_db = sfx_volume_db + base_off
	voice.play()

func _build_organic_footstep_wav(surface: String, variant: int) -> AudioStreamWAV:
	# Synthesizes soft, natural, zero-beep foley footfalls (gentle low-end heel contact + filtered surface brush)
	var dur := 0.088 + float(variant % 3) * 0.009
	var n := maxi(256, int(ceil(dur * float(MIX_RATE))))
	var buf := PackedFloat32Array()
	buf.resize(n)
	# Deterministic per-variant seed offset so each of the 4 steps has its own subtle micro-texture
	var saved_seed := _noise_seed
	_noise_seed = (1337 + variant * 9173 + surface.hash()) & 0x7fffffff
	var lp1 := 0.0
	var lp2 := 0.0
	var lp_hi := 0.0
	var hp_prev := 0.0
	var thud_a := 0.040
	var brush_a := 0.14
	var thud_g := 0.16
	var brush_g := 0.11
	var tap_g := 0.0
	var tap_a := 0.24
	match surface:
		"cobble":
			thud_a = 0.055; brush_a = 0.16; thud_g = 0.17; brush_g = 0.06; tap_g = 0.11; tap_a = 0.26
		"wood":
			thud_a = 0.062; brush_a = 0.12; thud_g = 0.20; brush_g = 0.05; tap_g = 0.09; tap_a = 0.18
		"dirt":
			thud_a = 0.045; brush_a = 0.22; thud_g = 0.14; brush_g = 0.12; tap_g = 0.03; tap_a = 0.22
		"wet":
			thud_a = 0.042; brush_a = 0.24; thud_g = 0.12; brush_g = 0.13; tap_g = 0.04; tap_a = 0.30
		_: # "grass"
			thud_a = 0.036; brush_a = 0.19; thud_g = 0.11; brush_g = 0.11; tap_g = 0.0; tap_a = 0.16
	for i in range(n):
		var u := float(i) / float(n)
		var raw := _next_noise()
		# Double-pole warm low-pass for muffled earth/boot weight (zero tonal sine beep!)
		lp1 = lerpf(lp1, raw, thud_a)
		lp2 = lerpf(lp2, lp1, thud_a * 0.85)
		var thud_env := sin(minf(1.0, u * 11.0) * PI * 0.5) * pow(maxf(0.0, 1.0 - u * 1.25), 2.4)
		# Soft band-shaped brush (subtle heel scuff / grass swish / gentle damp squish)
		lp_hi = lerpf(lp_hi, raw, brush_a)
		var hp := lp_hi - hp_prev * 0.65
		hp_prev = lp_hi
		var brush_u := clampf((u - 0.12) / 0.88, 0.0, 1.0)
		var brush_env := sin(brush_u * PI) * pow(1.0 - brush_u, 1.2)
		# Optional very brief muted sole tap for cobble/wood (pure filtered noise impulse, no pitch ring)
		var tap_env := sin(minf(1.0, u * 22.0) * PI * 0.5) * pow(maxf(0.0, 1.0 - u * 3.8), 2.8)
		var tap_s := lerpf(lp1, raw, tap_a) * tap_env * tap_g
		buf[i] = lp2 * thud_env * thud_g + hp * brush_env * brush_g + tap_s
	_noise_seed = saved_seed
	return _float_buf_to_wav(buf, false)

func pet_purr() -> void:
	if cutscene_active:
		return
	_play_cached_sfx("pet_purr", func():
		return _build_tone_seq([
			[620.0, 760.0, 0.11, 0.00, "sine", 0.18],
			[760.0, 680.0, 0.14, 0.10, "sine", 0.15],
		])
	)

func pet_bark() -> void:
	if cutscene_active:
		return
	_play_cached_sfx("pet_bark", func():
		return _build_sfx_mix([
			{"kind": "tone", "f0": 320.0, "f1": 210.0, "dur": 0.095, "delay": 0.00, "wave": "triangle", "vol": 0.26},
			{"kind": "noise", "dur": 0.06, "delay": 0.01, "vol": 0.12, "lp": 0.30},
			{"kind": "tone", "f0": 350.0, "f1": 225.0, "dur": 0.095, "delay": 0.14, "wave": "triangle", "vol": 0.24},
		])
	)

func night_owl() -> void:
	if cutscene_active:
		return
	_play_cached_sfx("night_owl", func():
		return _build_tone_seq([
			[440.0, 415.0, 0.18, 0.00, "sine", 0.14],
			[415.0, 345.0, 0.42, 0.26, "sine", 0.16],
		])
	)

func _get_active_bgm_player() -> AudioStreamPlayer:
	return _bgm_player if _bgm_active_idx == 0 else _bgm_player_b

func _get_inactive_bgm_player() -> AudioStreamPlayer:
	return _bgm_player_b if _bgm_active_idx == 0 else _bgm_player

func _get_playlist_paths(track_name: String) -> Array[String]:
	var found: Array[String] = []
	var cands: Array = BGM_PLAYLIST_PATHS.get(track_name, [])
	for cp in cands:
		var p := str(cp)
		var abs_p := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(abs_p) or ResourceLoader.exists(p):
			found.append(p)
	return found

func _load_mp3_stream(mp3_path: String) -> AudioStream:
	if _bgm_cache.has(mp3_path):
		return _bgm_cache[mp3_path]
	var loaded: AudioStream = null
	if ResourceLoader.exists(mp3_path):
		loaded = load(mp3_path) as AudioStream
	if loaded == null:
		var abs_p := ProjectSettings.globalize_path(mp3_path)
		if FileAccess.file_exists(abs_p):
			var bytes := FileAccess.get_file_as_bytes(abs_p)
			if bytes.size() > 1024:
				var mp3_s := AudioStreamMP3.new()
				mp3_s.data = bytes
				loaded = mp3_s
	if loaded != null:
		if loaded is AudioStreamMP3:
			(loaded as AudioStreamMP3).loop = false
		_bgm_cache[mp3_path] = loaded
	return loaded

func _get_enabled_village_indices(pl: Array[String]) -> Array[int]:
	var out: Array[int] = []
	for i in range(pl.size()):
		var fn := pl[i].get_file()
		if not bool(disabled_village_tracks.get(fn, false)):
			out.append(i)
	return out

func _get_bgm_stream(track_name: String, advance_playlist: bool = false) -> AudioStream:
	var pl := _get_playlist_paths(track_name)
	if not pl.is_empty():
		var idx := int(_bgm_playlist_idx.get(track_name, 0))
		if track_name == "village":
			var enabled_idxs := _get_enabled_village_indices(pl)
			if enabled_idxs.is_empty():
				return null
			if advance_playlist:
				if village_music_shuffle and enabled_idxs.size() > 1:
					var pick_pool: Array[int] = []
					for ei in enabled_idxs:
						if ei != idx:
							pick_pool.append(ei)
					idx = pick_pool[randi() % pick_pool.size()]
				else:
					var found_next := enabled_idxs[0]
					for ei in enabled_idxs:
						if ei > idx:
							found_next = ei
							break
					idx = found_next
			elif not enabled_idxs.has(idx):
				idx = enabled_idxs[0]
		elif advance_playlist:
			idx = (idx + 1) % pl.size()
		_bgm_playlist_idx[track_name] = idx
		var s := _load_mp3_stream(pl[idx])
		if s != null:
			return s
	if _bgm_cache.has(track_name):
		return _bgm_cache[track_name]
	var mp3_path: String = str(BGM_MP3_PATHS.get(track_name, ""))
	if not mp3_path.is_empty():
		var loaded := _load_mp3_stream(mp3_path)
		if loaded != null:
			_bgm_cache[track_name] = loaded
			return loaded
	return _get_or_build_bgm(track_name)

func _cancel_bgm_xfade() -> void:
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_loop_fading = false
	_bgm_end_fade_out = false
	_bgm_end_pause_t = 0.0
	_bgm_fade_in_t = 0.0
	_bgm_xfade_out = null
	_bgm_xfade_in = null
	_bgm_xfade_t = 0.0

func _start_equal_power_xfade(out_p: AudioStreamPlayer, in_p: AudioStreamPlayer, dur: float) -> void:
	_cancel_bgm_xfade()
	_bgm_loop_fading = true
	_bgm_xfade_out = out_p
	_bgm_xfade_in = in_p
	_bgm_xfade_dur = maxf(0.15, dur)
	_bgm_xfade_t = 0.0
	if in_p != null:
		in_p.volume_db = -60.0

func _process(delta: float) -> void:
	if _bgm_loop_fading:
		_bgm_xfade_t += delta
		var u := clampf(_bgm_xfade_t / maxf(0.05, _bgm_xfade_dur), 0.0, 1.0)
		var base_lin := db_to_linear(music_volume_db)
		var gain_out := cos(u * PI * 0.5) * base_lin
		var gain_in := sin(u * PI * 0.5) * base_lin
		if _bgm_xfade_out != null and is_instance_valid(_bgm_xfade_out):
			_bgm_xfade_out.volume_db = linear_to_db(maxf(0.0008, gain_out))
		if _bgm_xfade_in != null and is_instance_valid(_bgm_xfade_in):
			_bgm_xfade_in.volume_db = linear_to_db(maxf(0.0008, gain_in))
		if u >= 1.0:
			if _bgm_xfade_out != null and is_instance_valid(_bgm_xfade_out):
				_bgm_xfade_out.stop()
			if _bgm_xfade_in != null and is_instance_valid(_bgm_xfade_in):
				_bgm_xfade_in.volume_db = music_volume_db
			_bgm_loop_fading = false
			_bgm_xfade_out = null
			_bgm_xfade_in = null
		return
	if not music_enabled or _current_track.is_empty():
		return
	var cur := _get_active_bgm_player()
	if cur == null:
		return
	# Clean fade-in of newly started next track
	if _bgm_fade_in_t > 0.0:
		_bgm_fade_in_t = maxf(0.0, _bgm_fade_in_t - delta)
		var fi_u := 1.0 - (_bgm_fade_in_t / maxf(0.05, _bgm_fade_in_dur))
		var base_lin_in := db_to_linear(music_volume_db)
		cur.volume_db = linear_to_db(maxf(0.0008, sin(fi_u * PI * 0.5) * base_lin_in))
		if _bgm_fade_in_t <= 0.0:
			cur.volume_db = music_volume_db
		return
	# Peaceful natural breath between tracks (lets village ambience breathe before next song begins cleanly from 0:00!)
	if _bgm_end_pause_t > 0.0:
		_bgm_end_pause_t = maxf(0.0, _bgm_end_pause_t - delta)
		if _bgm_end_pause_t <= 0.0:
			var next_stream := _get_bgm_stream(_current_track, true)
			if next_stream != null:
				cur.stream = next_stream
				cur.volume_db = -54.0
				cur.play(0.0)
				_bgm_fade_in_dur = BGM_NEXT_FADE_IN_S
				_bgm_fade_in_t = BGM_NEXT_FADE_IN_S
		return
	# Smooth natural ending fade-out (NEVER overlaps out-of-beat phrases from mid-song!)
	if _bgm_end_fade_out:
		_bgm_xfade_t += delta
		var fo_u := clampf(_bgm_xfade_t / BGM_END_FADE_OUT_S, 0.0, 1.0)
		var base_lin_out := db_to_linear(music_volume_db)
		cur.volume_db = linear_to_db(maxf(0.0008, cos(fo_u * PI * 0.5) * base_lin_out))
		if fo_u >= 1.0 or not cur.playing:
			cur.stop()
			_bgm_end_fade_out = false
			_bgm_xfade_t = 0.0
			_bgm_end_pause_t = BGM_END_BREATH_S
		return
	if cur.stream == null or not (cur.stream is AudioStreamMP3):
		return
	var total_len := cur.stream.get_length()
	if not cur.playing:
		# Track reached natural EOF -> brief breath then start next track cleanly from 0:00
		_bgm_end_pause_t = BGM_END_BREATH_S
		return
	if total_len > 6.0 and cur.get_playback_position() >= total_len - (BGM_END_FADE_OUT_S + 0.35):
		_bgm_end_fade_out = true
		_bgm_xfade_t = 0.0

const VILLAGE_TRACK_TITLES: Array[String] = [
	"Green Hills of the Shire",
	"The Golden Lantern Inn",
	"Old Stone Bridge at Dawn",
	"Harvest Dance on the Green",
	"Pipeweed & Starlight",
	"Tales by the Hearth",
	"Misty Brook & Meadow",
	"Homeward to Solara",
	"Ballad of the Sunlit Spire",
	"Meadhall Hearthfire",
	"Wanderer's Lullaby",
	"Cloverfield Faire",
	"Echoes of Old Solara",
	"Road Through the Heather",
	"Fireside Lute & Whistle",
	"The Wayfarer's Mug",
	"Dusk at the Village Inn",
	"Lanterns Along the Brook",
	"Hearth & Cobblestone",
	"Breeze Through the Windmill",
]

func get_village_track_count() -> int:
	return _get_playlist_paths("village").size()

func get_village_track_title(idx: int) -> String:
	if idx >= 0 and idx < VILLAGE_TRACK_TITLES.size():
		return VILLAGE_TRACK_TITLES[idx]
	return "Track %d" % (idx + 1)

func get_current_village_track_idx() -> int:
	var pl := _get_playlist_paths("village")
	if pl.is_empty():
		return 0
	return clampi(int(_bgm_playlist_idx.get("village", 0)), 0, pl.size() - 1)

func is_village_track_enabled(idx: int) -> bool:
	var pl := _get_playlist_paths("village")
	if idx < 0 or idx >= pl.size():
		return false
	return not bool(disabled_village_tracks.get(pl[idx].get_file(), false))

func get_enabled_village_track_count() -> int:
	return _get_enabled_village_indices(_get_playlist_paths("village")).size()

func get_village_track_label() -> String:
	var pl := _get_playlist_paths("village")
	if pl.is_empty():
		return "Original Village Theme"
	var idx := get_current_village_track_idx()
	return "%d. %s" % [idx + 1, get_village_track_title(idx)]

func play_village_track_by_index(idx: int) -> String:
	var pl := _get_playlist_paths("village")
	if pl.is_empty():
		return get_village_track_label()
	idx = posmod(idx, pl.size())
	_bgm_playlist_idx["village"] = idx
	if not music_enabled:
		music_enabled = true
		_save_audio_settings()
	_current_track = "village"
	_overworld_track_memory = "village"
	var stream := _load_mp3_stream(pl[idx])
	if stream == null:
		return get_village_track_label()
	var cur := _get_active_bgm_player()
	var other := _get_inactive_bgm_player()
	_cancel_bgm_xfade()
	if other != null:
		other.stop()
	if cur != null:
		cur.stop()
		cur.stream = stream
		cur.volume_db = -54.0
		cur.play(0.0)
		_bgm_fade_in_dur = 0.85
		_bgm_fade_in_t = 0.85
	return get_village_track_label()

func toggle_village_track_enabled(idx: int) -> bool:
	var pl := _get_playlist_paths("village")
	if idx < 0 or idx >= pl.size():
		return false
	var fn := pl[idx].get_file()
	var was_disabled := bool(disabled_village_tracks.get(fn, false))
	if was_disabled:
		disabled_village_tracks.erase(fn)
	else:
		disabled_village_tracks[fn] = true
	_save_audio_settings()
	var now_enabled := was_disabled
	# If player just muted the song currently playing in town, smoothly move to next enabled track (or stop if all muted)
	if not now_enabled and _current_track == "village" and get_current_village_track_idx() == idx:
		var enabled_idxs := _get_enabled_village_indices(pl)
		if enabled_idxs.is_empty():
			var cur := _get_active_bgm_player()
			var other := _get_inactive_bgm_player()
			_cancel_bgm_xfade()
			if cur != null: cur.stop()
			if other != null: other.stop()
		else:
			var next_i := enabled_idxs[0]
			for ei in enabled_idxs:
				if ei > idx:
					next_i = ei
					break
			play_village_track_by_index(next_i)
	elif now_enabled and _current_track == "village" and music_enabled:
		var cur_p := _get_active_bgm_player()
		if cur_p != null and not cur_p.playing:
			play_village_track_by_index(idx)
	return now_enabled

func set_all_village_tracks_enabled(enabled: bool, keep_current: bool = false) -> void:
	var pl := _get_playlist_paths("village")
	var cur_idx := get_current_village_track_idx()
	disabled_village_tracks.clear()
	if not enabled:
		for i in range(pl.size()):
			if keep_current and i == cur_idx:
				continue
			disabled_village_tracks[pl[i].get_file()] = true
	_save_audio_settings()
	if not enabled and not keep_current and _current_track == "village":
		var cur := _get_active_bgm_player()
		var other := _get_inactive_bgm_player()
		_cancel_bgm_xfade()
		if cur != null: cur.stop()
		if other != null: other.stop()
	elif enabled and _current_track == "village" and music_enabled:
		var cur_p := _get_active_bgm_player()
		if cur_p != null and not cur_p.playing:
			play_village_track_by_index(cur_idx)

func toggle_village_shuffle() -> bool:
	village_music_shuffle = not village_music_shuffle
	_save_audio_settings()
	return village_music_shuffle

func switch_village_track(step: int = 1) -> String:
	var pl := _get_playlist_paths("village")
	if pl.is_empty():
		return get_village_track_label()
	var enabled_idxs := _get_enabled_village_indices(pl)
	var idx := get_current_village_track_idx()
	if not enabled_idxs.is_empty():
		var pos := enabled_idxs.find(idx)
		if pos == -1:
			idx = enabled_idxs[0]
		else:
			idx = enabled_idxs[posmod(pos + step, enabled_idxs.size())]
	else:
		idx = posmod(idx + step, pl.size())
	return play_village_track_by_index(idx)

func play_music(track_name: String, fade_s: float = 0.0) -> void:
	if track_name.is_empty():
		stop_music()
		return
	if track_name in ["village", "route", "mystic"]:
		_overworld_track_memory = track_name
	var cur := _get_active_bgm_player()
	if _current_track == track_name and cur != null and cur.playing:
		return
	_current_track = track_name
	if not music_enabled or cur == null:
		return
	var stream := _get_bgm_stream(track_name)
	if stream == null:
		return
	_cancel_bgm_xfade()
	var use_fade := fade_s if fade_s > 0.05 else (0.75 if cur.playing else 0.0)
	if use_fade > 0.05 and cur.playing:
		var nxt := _get_inactive_bgm_player()
		nxt.stream = stream
		nxt.play(0.0)
		_bgm_active_idx = 1 - _bgm_active_idx
		_start_equal_power_xfade(cur, nxt, use_fade)
	else:
		var other := _get_inactive_bgm_player()
		if other != null:
			other.stop()
		cur.stream = stream
		cur.volume_db = music_volume_db
		cur.play(0.0)

func rift_tear() -> void:
	_play_cached_sfx("rift_tear", func():
		return _build_sfx_mix([
			{"kind": "noise", "dur": 0.95, "delay": 0.0,  "vol": 0.44, "lp": 0.14},
			{"kind": "tone",  "f0": 118.0, "f1": 36.0, "dur": 0.85, "delay": 0.0,  "wave": "saw",  "vol": 0.30},
			{"kind": "tone",  "f0": 540.0, "f1": 165.0, "dur": 0.55, "delay": 0.05, "wave": "triangle", "vol": 0.22},
			{"kind": "noise", "dur": 0.65, "delay": 0.22, "vol": 0.28, "lp": 0.06},
		])
	)

func guildhall_crash() -> void:
	_play_cached_sfx("guildhall_crash", func():
		return _build_sfx_mix([
			{"kind": "noise", "dur": 0.42, "delay": 0.0,  "vol": 0.48, "lp": 0.26},
			{"kind": "tone",  "f0": 145.0, "f1": 42.0, "dur": 0.36, "delay": 0.0,  "wave": "triangle", "vol": 0.36},
			{"kind": "noise", "dur": 0.28, "delay": 0.10, "vol": 0.30, "lp": 0.45},
		])
	)

func azure_shockwave() -> void:
	_play_cached_sfx("azure_shockwave", func():
		return _build_sfx_mix([
			{"kind": "tone",  "f0": 523.25, "f1": 1046.5, "dur": 0.45, "delay": 0.0,  "wave": "harp", "vol": 0.34},
			{"kind": "tone",  "f0": 659.25, "f1": 1318.5, "dur": 0.55, "delay": 0.04, "wave": "sine", "vol": 0.28},
			{"kind": "tone",  "f0": 160.0,  "f1": 48.0,   "dur": 0.72, "delay": 0.02, "wave": "sine", "vol": 0.38},
			{"kind": "noise", "dur": 0.68,  "delay": 0.06, "vol": 0.32, "lp": 0.22},
			{"kind": "tone",  "f0": 1174.6, "f1": 1568.0, "dur": 0.42, "delay": 0.16, "wave": "harp", "vol": 0.22},
		])
	)

func resume_overworld_music(fade_s: float = 0.40) -> void:
	play_music(_overworld_track_memory if not _overworld_track_memory.is_empty() else "village", fade_s)

func set_overworld_music_memory(track_name: String) -> void:
	if not track_name.is_empty():
		_overworld_track_memory = track_name

func stop_music() -> void:
	_current_track = ""
	_cancel_bgm_xfade()
	if _bgm_player != null:
		_bgm_player.stop()
	if _bgm_player_b != null:
		_bgm_player_b.stop()

# ==============================================================================
# PUBLIC SFX API (ALL 22 SOUND CUES FROM Wildbound 2D sound.ts!)
# ==============================================================================
func blip() -> void:
	_play_cached_sfx("blip", func():
		return _build_tone_seq([[520.0, 520.0, 0.045, 0.0, "sine", 0.34]])
	)

func confirm() -> void:
	_play_cached_sfx("confirm", func():
		return _build_tone_seq([
			[480.0, 480.0, 0.06, 0.0, "triangle", 0.38],
			[680.0, 680.0, 0.09, 0.05, "triangle", 0.40],
		])
	)

func encounter() -> void:
	_play_cached_sfx("encounter", func():
		return _build_tone_seq([
			[330.0, 330.0, 0.09, 0.00, "saw", 0.34],
			[392.0, 392.0, 0.09, 0.075, "saw", 0.36],
			[494.0, 494.0, 0.10, 0.15, "saw", 0.38],
			[660.0, 660.0, 0.16, 0.225, "saw", 0.42],
		])
	)

func move_cast(vfx_type: String = "impact") -> void:
	var key := "cast_%s" % vfx_type
	_play_cached_sfx(key, func():
		match vfx_type:
			"burst":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 420.0, "f1": 160.0, "dur": 0.24, "delay": 0.0, "wave": "saw", "vol": 0.32},
					{"kind": "noise", "dur": 0.26, "delay": 0.0, "vol": 0.30, "lp": 0.24},
				])
			"wave":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 260.0, "f1": 540.0, "dur": 0.26, "delay": 0.0, "wave": "sine", "vol": 0.34},
					{"kind": "noise", "dur": 0.25, "delay": 0.02, "vol": 0.24, "lp": 0.20},
				])
			"spark":
				return _build_tone_seq([
					[880.0, 440.0, 0.06, 0.00, "square", 0.26],
					[1320.0, 660.0, 0.08, 0.055, "square", 0.28],
					[1760.0, 990.0, 0.09, 0.11, "saw", 0.24],
				])
			"leaf":
				return _build_tone_seq([
					[620.0, 840.0, 0.06, 0.00, "triangle", 0.30],
					[740.0, 960.0, 0.06, 0.05, "triangle", 0.30],
					[860.0, 1080.0, 0.08, 0.10, "triangle", 0.32],
				])
			"beam":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 320.0, "f1": 940.0, "dur": 0.30, "delay": 0.0, "wave": "sine", "vol": 0.34},
					{"kind": "tone", "f0": 480.0, "f1": 1410.0, "dur": 0.28, "delay": 0.03, "wave": "triangle", "vol": 0.22},
				])
			"gust":
				return _build_sfx_mix([
					{"kind": "noise", "dur": 0.30, "delay": 0.0, "vol": 0.30, "lp": 0.18},
					{"kind": "tone", "f0": 340.0, "f1": 620.0, "dur": 0.24, "delay": 0.02, "wave": "sine", "vol": 0.22},
				])
			"slash":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 920.0, "f1": 240.0, "dur": 0.15, "delay": 0.0, "wave": "saw", "vol": 0.30},
					{"kind": "noise", "dur": 0.14, "delay": 0.01, "vol": 0.26, "lp": 0.45},
				])
			"rock":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 170.0, "f1": 68.0, "dur": 0.22, "delay": 0.0, "wave": "triangle", "vol": 0.46},
					{"kind": "noise", "dur": 0.18, "delay": 0.02, "vol": 0.32, "lp": 0.16},
				])
			"shadow":
				return _build_tone_seq([
					[220.0, 145.0, 0.18, 0.00, "saw", 0.30],
					[165.0, 98.0, 0.22, 0.09, "triangle", 0.34],
				])
			"bite":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 290.0, "f1": 110.0, "dur": 0.12, "delay": 0.0, "wave": "saw", "vol": 0.36},
					{"kind": "noise", "dur": 0.09, "delay": 0.02, "vol": 0.34, "lp": 0.40},
				])
			"peck":
				return _build_tone_seq([
					[920.0, 480.0, 0.065, 0.00, "triangle", 0.34],
					[1040.0, 560.0, 0.065, 0.065, "triangle", 0.36],
				])
			"frost":
				return _build_tone_seq([
					[1175.0, 1175.0, 0.09, 0.00, "sine", 0.26],
					[1568.0, 1568.0, 0.10, 0.05, "sine", 0.28],
					[2093.0, 1760.0, 0.14, 0.10, "triangle", 0.26],
				])
			"spore":
				return _build_tone_seq([
					[440.0, 587.0, 0.11, 0.00, "sine", 0.26],
					[523.0, 698.0, 0.13, 0.08, "sine", 0.26],
				])
			"drain":
				return _build_tone_seq([
					[280.0, 420.0, 0.12, 0.00, "sine", 0.30],
					[360.0, 540.0, 0.12, 0.09, "sine", 0.30],
					[460.0, 690.0, 0.14, 0.18, "triangle", 0.32],
				])
			"buff", "rally":
				return _build_tone_seq([
					[440.0, 440.0, 0.08, 0.00, "triangle", 0.30],
					[554.0, 554.0, 0.08, 0.07, "triangle", 0.32],
					[659.0, 659.0, 0.12, 0.14, "triangle", 0.36],
				])
			"growl":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 185.0, "f1": 115.0, "dur": 0.24, "delay": 0.0, "wave": "saw", "vol": 0.30},
					{"kind": "tone", "f0": 140.0, "f1": 92.0, "dur": 0.22, "delay": 0.05, "wave": "triangle", "vol": 0.32},
				])
			"glare":
				return _build_tone_seq([
					[980.0, 620.0, 0.07, 0.00, "saw", 0.26],
					[1240.0, 520.0, 0.11, 0.06, "saw", 0.28],
				])
			"shield":
				return _build_tone_seq([
					[330.0, 440.0, 0.08, 0.00, "triangle", 0.32],
					[523.0, 660.0, 0.12, 0.07, "sine", 0.34],
				])
			"haste":
				return _build_tone_seq([
					[520.0, 780.0, 0.06, 0.00, "sine", 0.28],
					[780.0, 1180.0, 0.08, 0.05, "triangle", 0.30],
				])
			"smoke":
				return _build_sfx_mix([
					{"kind": "noise", "dur": 0.32, "delay": 0.0, "vol": 0.32, "lp": 0.14},
					{"kind": "tone", "f0": 210.0, "f1": 130.0, "dur": 0.24, "delay": 0.02, "wave": "sine", "vol": 0.20},
				])
			"lullaby":
				return _build_tone_seq([
					[523.25, 523.25, 0.12, 0.00, "sine", 0.26],
					[659.25, 659.25, 0.12, 0.10, "sine", 0.26],
					[587.33, 493.88, 0.18, 0.20, "sine", 0.24],
				])
			"ember_bite":
				# Authentic snappy jaw-chomp CRUNCH (sharp tooth snap + dry bone crunch + short hot sear hiss — zero laser tones!)
				return _build_sfx_mix([
					{"kind": "tone",  "f0": 215.0, "f1": 56.0, "dur": 0.055, "delay": 0.000, "wave": "triangle", "vol": 0.46},
					{"kind": "noise", "dur": 0.032, "delay": 0.004, "vol": 0.62, "lp": 0.92},
					{"kind": "noise", "dur": 0.058, "delay": 0.036, "vol": 0.56, "lp": 0.78},
					{"kind": "tone",  "f0": 168.0, "f1": 46.0, "dur": 0.068, "delay": 0.040, "wave": "saw", "vol": 0.34},
					{"kind": "noise", "dur": 0.030, "delay": 0.112, "vol": 0.46, "lp": 0.90},
					{"kind": "tone",  "f0": 148.0, "f1": 50.0, "dur": 0.052, "delay": 0.110, "wave": "triangle", "vol": 0.32},
					{"kind": "noise", "dur": 0.175, "delay": 0.145, "vol": 0.24, "lp": 0.62},
				])
			"vortex":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 240.0, "f1": 620.0, "dur": 0.30, "delay": 0.0, "wave": "sine", "vol": 0.34},
					{"kind": "noise", "dur": 0.30, "delay": 0.02, "vol": 0.28, "lp": 0.22},
				])
			"supernova", "meteor":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 180.0, "f1": 48.0, "dur": 0.44, "delay": 0.0, "wave": "saw", "vol": 0.44},
					{"kind": "tone", "f0": 520.0, "f1": 1040.0, "dur": 0.24, "delay": 0.04, "wave": "triangle", "vol": 0.30},
					{"kind": "noise", "dur": 0.46, "delay": 0.06, "vol": 0.38, "lp": 0.22},
				])
			"maelstrom", "tsunami":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 190.0, "f1": 680.0, "dur": 0.42, "delay": 0.0, "wave": "sine", "vol": 0.38},
					{"kind": "noise", "dur": 0.46, "delay": 0.02, "vol": 0.34, "lp": 0.24},
				])
			"worldbloom", "aether_nova", "prism_shroud", "crystal_snap":
				return _build_tone_seq([
					[440.0, 659.25, 0.12, 0.00, "triangle", 0.34],
					[554.37, 880.0, 0.14, 0.08, "sine", 0.36],
					[659.25, 1174.6, 0.22, 0.16, "triangle", 0.38],
				])
			"chirp", "pollen_drift", "cotton_fluff":
				return _build_tone_seq([
					[680.0, 920.0, 0.08, 0.00, "sine", 0.30],
					[820.0, 1120.0, 0.10, 0.07, "sine", 0.32],
				])
			"tail_flick", "feather_fluff", "dew_trail", "root_snare":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 480.0, "f1": 310.0, "dur": 0.16, "delay": 0.0, "wave": "triangle", "vol": 0.28},
					{"kind": "noise", "dur": 0.15, "delay": 0.02, "vol": 0.22, "lp": 0.36},
				])
			"dust_kick", "burrow_ambush", "cobble_roll":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 210.0, "f1": 74.0, "dur": 0.22, "delay": 0.0, "wave": "saw", "vol": 0.36},
					{"kind": "noise", "dur": 0.24, "delay": 0.02, "vol": 0.30, "lp": 0.20},
				])
			"sky_plunge":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 880.0, "f1": 240.0, "dur": 0.24, "delay": 0.0, "wave": "triangle", "vol": 0.34},
					{"kind": "noise", "dur": 0.24, "delay": 0.02, "vol": 0.30, "lp": 0.42},
				])
			"cinder_wisp":
				return _build_tone_seq([
					[520.0, 740.0, 0.10, 0.00, "triangle", 0.30],
					[660.0, 980.0, 0.14, 0.08, "sine", 0.32],
				])
			"obsidian_guard", "tide_barrier", "root_ward":
				return _build_tone_seq([
					[330.0, 440.0, 0.08, 0.00, "triangle", 0.32],
					[523.0, 660.0, 0.14, 0.07, "sine", 0.36],
				])
			"ember_dash", "aqua_jet":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 680.0, "f1": 240.0, "dur": 0.18, "delay": 0.0, "wave": "saw", "vol": 0.32},
					{"kind": "noise", "dur": 0.16, "delay": 0.01, "vol": 0.28, "lp": 0.38},
				])
			"abyssal_bite":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 260.0, "f1": 95.0, "dur": 0.16, "delay": 0.0, "wave": "saw", "vol": 0.38},
					{"kind": "noise", "dur": 0.18, "delay": 0.02, "vol": 0.32, "lp": 0.26},
				])
			"overdrive":
				return _build_tone_seq([
					[330.0, 495.0, 0.09, 0.00, "saw", 0.30],
					[495.0, 740.0, 0.11, 0.07, "saw", 0.32],
					[740.0, 990.0, 0.15, 0.14, "triangle", 0.36],
				])
			"inferno_vortex":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 300.0, "f1": 620.0, "dur": 0.36, "delay": 0.0, "wave": "saw", "vol": 0.34},
					{"kind": "noise", "dur": 0.38, "delay": 0.02, "vol": 0.34, "lp": 0.24},
				])
			"thorn_barrage":
				return _build_tone_seq([
					[780.0, 420.0, 0.06, 0.00, "saw", 0.28],
					[880.0, 460.0, 0.06, 0.05, "saw", 0.30],
					[980.0, 520.0, 0.08, 0.10, "saw", 0.32],
				])
			"eruption":
				return _build_sfx_mix([
					{"kind": "tone", "f0": 150.0, "f1": 52.0, "dur": 0.34, "delay": 0.0, "wave": "saw", "vol": 0.42},
					{"kind": "noise", "dur": 0.36, "delay": 0.02, "vol": 0.36, "lp": 0.18},
				])
			"pounce":
				return _build_tone_seq([
					[480.0, 960.0, 0.06, 0.00, "triangle", 0.32],
					[320.0, 140.0, 0.09, 0.05, "triangle", 0.38],
				])
			"tackle", _:
				return _build_tone_seq([[280.0, 120.0, 0.13, 0.0, "triangle", 0.38]])
	)

func hit(super_effective: bool = false, vfx_type: String = "impact") -> void:
	var key := "hit_%s_%s" % ["se" if super_effective else "n", vfx_type]
	_play_cached_sfx(key, func():
		var parts: Array = [
			{"kind": "tone", "f0": 195.0 if super_effective else 160.0, "f1": 62.0, "dur": 0.16, "delay": 0.0, "wave": "triangle", "vol": 0.50},
			{"kind": "noise", "dur": 0.12, "delay": 0.0, "vol": 0.36, "lp": 0.35},
		]
		if super_effective:
			parts.append({"kind": "tone", "f0": 620.0, "f1": 880.0, "dur": 0.13, "delay": 0.04, "wave": "saw", "vol": 0.28})
			parts.append({"kind": "tone", "f0": 880.0, "f1": 1175.0, "dur": 0.15, "delay": 0.11, "wave": "triangle", "vol": 0.30})
		return _build_sfx_mix(parts)
	)

func core_shake() -> void:
	_play_cached_sfx("core_shake", func():
		return _build_tone_seq([
			[320.0, 430.0, 0.09, 0.00, "sine", 0.34],
			[430.0, 310.0, 0.09, 0.09, "sine", 0.30],
		])
	)

func capture_success() -> void:
	_play_cached_sfx("capture_success", func():
		return _build_tone_seq([
			[523.25, 523.25, 0.10, 0.00, "triangle", 0.40],
			[659.25, 659.25, 0.10, 0.09, "triangle", 0.42],
			[783.99, 783.99, 0.11, 0.18, "triangle", 0.44],
			[1046.50, 1046.50, 0.26, 0.28, "triangle", 0.50],
		])
	)

func heal() -> void:
	_play_cached_sfx("heal", func():
		return _build_tone_seq([
			[440.0, 440.0, 0.11, 0.00, "sine", 0.34],
			[554.37, 554.37, 0.11, 0.10, "sine", 0.36],
			[659.25, 659.25, 0.12, 0.20, "sine", 0.38],
			[880.0, 880.0, 0.26, 0.30, "sine", 0.44],
		])
	)

func level_up() -> void:
	_play_cached_sfx("level_up", func():
		return _build_tone_seq([
			[523.25, 523.25, 0.09, 0.00, "triangle", 0.40],
			[659.25, 659.25, 0.09, 0.08, "triangle", 0.42],
			[783.99, 783.99, 0.10, 0.16, "triangle", 0.44],
			[1046.50, 1046.50, 0.24, 0.25, "triangle", 0.50],
		])
	)

func evolve_pulse() -> void:
	_play_cached_sfx("evolve_pulse", func():
		return _build_tone_seq([
			[392.00, 587.33, 0.14, 0.00, "sine", 0.32],
			[523.25, 783.99, 0.16, 0.12, "triangle", 0.36],
		])
	)

func evolve_fanfare() -> void:
	_play_cached_sfx("evolve_fanfare", func():
		return _build_tone_seq([
			[523.25, 523.25, 0.10, 0.00, "triangle", 0.42],
			[659.25, 659.25, 0.10, 0.09, "triangle", 0.44],
			[783.99, 783.99, 0.11, 0.18, "triangle", 0.46],
			[1046.50, 1046.50, 0.13, 0.28, "triangle", 0.48],
			[987.77, 1046.50, 0.11, 0.40, "sine", 0.44],
			[1318.51, 1318.51, 0.34, 0.50, "triangle", 0.54],
		])
	)

func skill_level_up() -> void:
	_play_cached_sfx("skill_level_up", func():
		return _build_tone_seq([
			[392.0, 392.0, 0.09, 0.00, "triangle", 0.40],
			[493.88, 493.88, 0.09, 0.085, "triangle", 0.42],
			[587.33, 587.33, 0.10, 0.17, "triangle", 0.44],
			[783.99, 783.99, 0.11, 0.26, "triangle", 0.46],
			[987.77, 987.77, 0.11, 0.36, "triangle", 0.46],
			[1174.66, 1174.66, 0.30, 0.46, "triangle", 0.52],
		])
	)

func faint() -> void:
	_play_cached_sfx("faint", func():
		return _build_sfx_mix([
			{"kind": "tone", "f0": 380.0, "f1": 150.0, "dur": 0.24, "delay": 0.00, "wave": "triangle", "vol": 0.42},
			{"kind": "tone", "f0": 260.0, "f1": 92.0, "dur": 0.30, "delay": 0.16, "wave": "sine", "vol": 0.40},
		])
	)

func pickup() -> void:
	_play_cached_sfx("pickup", func():
		return _build_tone_seq([
			[660.0, 660.0, 0.06, 0.00, "sine", 0.34],
			[990.0, 990.0, 0.10, 0.05, "sine", 0.36],
		])
	)

func bow_release(is_crit: bool = false) -> void:
	_play_cached_sfx("bow_rel_" + ("crit" if is_crit else "norm"), func():
		return _build_sfx_mix([
			{"kind": "tone",  "f0": 265.0 if not is_crit else 320.0, "f1": 112.0, "dur": 0.12, "delay": 0.00, "wave": "triangle", "vol": 0.44},
			{"kind": "tone",  "f0": 440.0, "f1": 175.0, "dur": 0.09, "delay": 0.01, "wave": "sine", "vol": 0.24},
			{"kind": "noise", "dur": 0.17, "delay": 0.015, "vol": 0.36, "lp": 0.72},
		])
	)

func arrow_hit(is_crit: bool = false) -> void:
	_play_cached_sfx("arrow_hit_" + ("crit" if is_crit else "norm"), func():
		return _build_sfx_mix([
			{"kind": "tone",  "f0": 195.0, "f1": 58.0, "dur": 0.075, "delay": 0.00, "wave": "triangle", "vol": 0.46},
			{"kind": "noise", "dur": 0.045, "delay": 0.00, "vol": 0.44, "lp": 0.80},
			{"kind": "tone",  "f0": 780.0 if is_crit else 320.0, "f1": 1180.0 if is_crit else 210.0, "dur": 0.09, "delay": 0.03, "wave": "triangle", "vol": 0.28 if is_crit else 0.12},
		])
	)

func water_plop(big: bool = false) -> void:
	if cutscene_active:
		return
	var key := "water_plop_big" if big else "water_plop_small"
	_play_cached_sfx(key, func():
		if big:
			return _build_sfx_mix([
				{"kind": "tone", "f0": 185.0, "f1": 520.0, "dur": 0.11, "delay": 0.00, "wave": "sine", "vol": 0.24},
				{"kind": "tone", "f0": 420.0, "f1": 240.0, "dur": 0.09, "delay": 0.06, "wave": "sine", "vol": 0.14},
				{"kind": "noise", "dur": 0.16, "delay": 0.01, "vol": 0.15, "lp": 0.28},
			])
		return _build_sfx_mix([
			{"kind": "tone", "f0": 260.0, "f1": 680.0, "dur": 0.085, "delay": 0.00, "wave": "sine", "vol": 0.22},
			{"kind": "noise", "dur": 0.11, "delay": 0.01, "vol": 0.11, "lp": 0.32},
		])
	)

func frog_ribbit() -> void:
	if cutscene_active:
		return
	_play_cached_sfx("frog_ribbit", func():
		return _build_sfx_mix([
			{"kind": "tone", "f0": 240.0, "f1": 410.0, "dur": 0.065, "delay": 0.00, "wave": "triangle", "vol": 0.16},
			{"kind": "tone", "f0": 210.0, "f1": 470.0, "dur": 0.085, "delay": 0.075, "wave": "triangle", "vol": 0.18},
		])
	)

func wood_chop(variant: int = 0) -> void:
	var key := "wood_chop_%d" % (variant % 3)
	var pitch_mul := 1.0 + float((variant % 3) - 1) * 0.07
	_play_cached_sfx(key, func():
		return _build_sfx_mix([
			# Punchy hollow timber body thwack
			{"kind": "tone", "f0": 185.0 * pitch_mul, "f1": 74.0 * pitch_mul, "dur": 0.11, "delay": 0.0, "wave": "triangle", "vol": 0.52},
			# Crisp bark-bite crack snap
			{"kind": "tone", "f0": 520.0 * pitch_mul, "f1": 210.0 * pitch_mul, "dur": 0.055, "delay": 0.006, "wave": "saw", "vol": 0.22},
			{"kind": "noise", "dur": 0.075, "delay": 0.004, "vol": 0.34, "lp": 0.32},
		])
	)

func tree_fall() -> void:
	_play_cached_sfx("tree_fall", func():
		return _build_sfx_mix([
			# Timber creak & snap
			{"kind": "tone", "f0": 240.0, "f1": 130.0, "dur": 0.22, "delay": 0.0, "wave": "saw", "vol": 0.24},
			# Rustling canopy fall
			{"kind": "noise", "dur": 0.36, "delay": 0.08, "vol": 0.28, "lp": 0.22},
			# Grounded woodland thump
			{"kind": "tone", "f0": 115.0, "f1": 44.0, "dur": 0.24, "delay": 0.26, "wave": "triangle", "vol": 0.56},
			{"kind": "noise", "dur": 0.14, "delay": 0.27, "vol": 0.30, "lp": 0.14},
		])
	)

func tree_sprout() -> void:
	_play_cached_sfx("tree_sprout", func():
		return _build_tone_seq([
			[440.0, 554.37, 0.07, 0.00, "sine", 0.26],
			[554.37, 659.25, 0.08, 0.06, "sine", 0.28],
			[659.25, 880.0, 0.12, 0.12, "triangle", 0.30],
		])
	)

func mine_clink(swing_idx: int = 0) -> void:
	var key := "mine_clink_%d" % (swing_idx % 3)
	var pitches: Array[float] = [0.95, 1.03, 1.11]
	var pitch_mul: float = pitches[swing_idx % 3]
	_play_cached_sfx(key, func():
		return _build_sfx_mix([
			# Bright metallic pickaxe ring on mineral stone
			{"kind": "tone", "f0": 1480.0 * pitch_mul, "f1": 1120.0 * pitch_mul, "dur": 0.13, "delay": 0.0, "wave": "triangle", "vol": 0.42},
			{"kind": "tone", "f0": 2320.0 * pitch_mul, "f1": 1840.0 * pitch_mul, "dur": 0.09, "delay": 0.004, "wave": "sine", "vol": 0.28},
			# Solid stone thud + gravel chip burst
			{"kind": "tone", "f0": 220.0 * pitch_mul, "f1": 92.0 * pitch_mul, "dur": 0.085, "delay": 0.0, "wave": "triangle", "vol": 0.44},
			{"kind": "noise", "dur": 0.065, "delay": 0.006, "vol": 0.32, "lp": 0.42},
		])
	)

func rock_shatter() -> void:
	_play_cached_sfx("rock_shatter", func():
		return _build_sfx_mix([
			# Sharp stone fracture crack
			{"kind": "tone", "f0": 310.0, "f1": 86.0, "dur": 0.18, "delay": 0.0, "wave": "saw", "vol": 0.28},
			# Cascading mineral crumble
			{"kind": "noise", "dur": 0.32, "delay": 0.04, "vol": 0.38, "lp": 0.28},
			{"kind": "tone", "f0": 145.0, "f1": 52.0, "dur": 0.24, "delay": 0.12, "wave": "triangle", "vol": 0.50},
		])
	)

func cook_sizzle(variant: int = 0) -> void:
	var key := "cook_sizzle_%d" % (variant % 2)
	var lp := 0.36 if (variant % 2 == 0) else 0.44
	_play_cached_sfx(key, func():
		return _build_sfx_mix([
			{"kind": "noise", "dur": 0.28, "delay": 0.0, "vol": 0.22, "lp": lp},
			{"kind": "tone", "f0": 310.0, "f1": 420.0, "dur": 0.08, "delay": 0.06, "wave": "sine", "vol": 0.14},
		])
	)

func cook_success() -> void:
	_play_cached_sfx("cook_success", func():
		return _build_tone_seq([
			[523.25, 523.25, 0.07, 0.00, "triangle", 0.34],
			[659.25, 659.25, 0.08, 0.06, "triangle", 0.38],
			[783.99, 783.99, 0.13, 0.12, "sine", 0.40],
		])
	)

func cook_burn() -> void:
	_play_cached_sfx("cook_burn", func():
		return _build_sfx_mix([
			{"kind": "noise", "dur": 0.24, "delay": 0.0, "vol": 0.30, "lp": 0.24},
			{"kind": "tone", "f0": 260.0, "f1": 115.0, "dur": 0.22, "delay": 0.04, "wave": "saw", "vol": 0.26},
		])
	)

func fire_stoke() -> void:
	_play_cached_sfx("fire_stoke", func():
		return _build_sfx_mix([
			{"kind": "tone", "f0": 150.0, "f1": 75.0, "dur": 0.12, "delay": 0.0, "wave": "triangle", "vol": 0.40},
			{"kind": "noise", "dur": 0.34, "delay": 0.04, "vol": 0.32, "lp": 0.22},
			{"kind": "tone", "f0": 320.0, "f1": 540.0, "dur": 0.18, "delay": 0.10, "wave": "sine", "vol": 0.18},
		])
	)

func splash() -> void:
	if cutscene_active:
		return
	_play_cached_sfx("splash", func():
		return _build_sfx_mix([
			{"kind": "noise", "dur": 0.20, "delay": 0.0, "vol": 0.32, "lp": 0.26},
			{"kind": "tone", "f0": 520.0, "f1": 210.0, "dur": 0.14, "delay": 0.02, "wave": "sine", "vol": 0.24},
		])
	)

func fish_catch(is_trophy: bool = false) -> void:
	var key := "fish_trophy" if is_trophy else "fish_catch"
	_play_cached_sfx(key, func():
		if is_trophy:
			return _build_tone_seq([
				[523.25, 523.25, 0.09, 0.00, "triangle", 0.42],
				[659.25, 659.25, 0.09, 0.08, "triangle", 0.44],
				[783.99, 783.99, 0.10, 0.16, "triangle", 0.46],
				[1046.50, 1046.50, 0.12, 0.25, "triangle", 0.48],
				[1318.51, 1318.51, 0.28, 0.36, "triangle", 0.52],
			])
		return _build_tone_seq([
			[523.25, 523.25, 0.08, 0.00, "triangle", 0.38],
			[659.25, 659.25, 0.08, 0.075, "triangle", 0.40],
			[783.99, 783.99, 0.18, 0.15, "triangle", 0.44],
		])
	)

func chest_open() -> void:
	_play_cached_sfx("chest_open", func():
		return _build_tone_seq([
			[392.0, 392.0, 0.09, 0.00, "triangle", 0.38],
			[523.25, 523.25, 0.09, 0.09, "triangle", 0.40],
			[659.25, 659.25, 0.10, 0.18, "triangle", 0.42],
			[783.99, 783.99, 0.24, 0.28, "triangle", 0.48],
		])
	)

func door_creak() -> void:
	_play_cached_sfx("door_creak", func():
		return _build_sfx_mix([
			{"kind": "tone", "f0": 185.0, "f1": 132.0, "dur": 0.12, "delay": 0.0, "wave": "triangle", "vol": 0.26},
			{"kind": "noise", "dur": 0.09, "delay": 0.02, "vol": 0.14, "lp": 0.14},
		])
	)

func village_bird() -> void:
	if cutscene_active:
		return
	_play_cached_sfx("village_bird", func():
		return _build_tone_seq([
			[1580.0, 2180.0, 0.065, 0.00, "sine", 0.14],
			[1920.0, 1460.0, 0.075, 0.075, "sine", 0.12],
			[1680.0, 2240.0, 0.070, 0.18, "sine", 0.13],
		])
	)

func item_received() -> void:
	_play_cached_sfx("item_received", func():
		return _build_tone_seq([
			[587.33, 587.33, 0.08, 0.00, "triangle", 0.38],
			[739.99, 739.99, 0.08, 0.075, "triangle", 0.40],
			[880.00, 880.00, 0.10, 0.15, "triangle", 0.44],
			[1174.66, 1174.66, 0.22, 0.24, "triangle", 0.48],
		])
	)

func quest_objective_click() -> void:
	# Crisp, tactile two-note golden bell lock-on ping when clicking any world quest objective!
	_play_cached_sfx("quest_objective_click", func():
		return _build_tone_seq([
			[783.99, 783.99, 0.065, 0.00, "harp", 0.34],
			[1174.66, 1174.66, 0.14, 0.055, "sine", 0.36],
		])
	)

# ==============================================================================
# INTERNAL SFX SYNTHESIS ENGINE (16-bit PCM AudioStreamWAV)
# ==============================================================================
func _play_cached_sfx(key: String, builder: Callable) -> void:
	if not sfx_enabled or _sfx_voices.is_empty():
		return
	var stream: AudioStreamWAV = _sfx_cache.get(key, null)
	if stream == null:
		stream = builder.call()
		if stream != null:
			_sfx_cache[key] = stream
	if stream == null:
		return
	var voice := _sfx_voices[_sfx_voice_idx % _sfx_voices.size()]
	_sfx_voice_idx += 1
	voice.stream = stream
	voice.pitch_scale = 1.0
	voice.volume_db = sfx_volume_db
	voice.play()

func _build_tone_seq(notes: Array) -> AudioStreamWAV:
	var parts: Array = []
	for n in notes:
		parts.append({
			"kind": "tone",
			"f0": float(n[0]),
			"f1": float(n[1]),
			"dur": float(n[2]),
			"delay": float(n[3]),
			"wave": str(n[4]),
			"vol": float(n[5]),
		})
	return _build_sfx_mix(parts)

func _build_sfx_mix(parts: Array) -> AudioStreamWAV:
	var total_dur := 0.05
	for p in parts:
		total_dur = maxf(total_dur, float(p.get("delay", 0.0)) + float(p.get("dur", 0.1)))
	var n_samples := maxi(64, int(ceil((total_dur + 0.03) * float(MIX_RATE))))
	var buf := PackedFloat32Array()
	buf.resize(n_samples)

	for p in parts:
		var delay_s: float = float(p.get("delay", 0.0))
		var dur_s: float = float(p.get("dur", 0.1))
		var vol: float = float(p.get("vol", 0.35))
		var start_i := clampi(int(delay_s * float(MIX_RATE)), 0, n_samples - 1)
		var count_i := mini(n_samples - start_i, maxi(1, int(dur_s * float(MIX_RATE))))
		if str(p.get("kind", "tone")) == "noise":
			var lp: float = clampf(float(p.get("lp", 0.30)), 0.04, 1.0)
			var filt := 0.0
			for i in range(count_i):
				var u := float(i) / float(count_i)
				var env := sin(minf(1.0, u * 16.0) * PI * 0.5) * pow(1.0 - u, 1.45)
				filt = lerpf(filt, _next_noise(), lp)
				buf[start_i + i] += filt * env * vol
		else:
			var f0: float = float(p.get("f0", 440.0))
			var f1: float = float(p.get("f1", f0))
			var wave: String = str(p.get("wave", "triangle"))
			var phase := 0.0
			for i in range(count_i):
				var u := float(i) / float(count_i)
				var env := sin(minf(1.0, u * 18.0) * PI * 0.5) * pow(1.0 - u, 1.35)
				var freq := lerpf(f0, f1, u)
				phase = fposmod(phase + freq / float(MIX_RATE), 1.0)
				buf[start_i + i] += _sample_wave(wave, phase) * env * vol

	return _float_buf_to_wav(buf, false)

func _sample_wave(wave: String, p: float) -> float:
	match wave:
		"sine":
			return sin(p * TAU)
		"triangle":
			return 4.0 * absf(p - 0.5) - 1.0
		"square":
			return (0.72 if p < 0.5 else -0.72)
		"saw":
			return (2.0 * p - 1.0) * 0.65
		"flute":
			return sin(p * TAU) * 0.78 + sin(p * TAU * 2.0) * 0.18 + sin(p * TAU * 3.0) * 0.04
		"harp":
			return sin(p * TAU) * 0.64 + sin(p * TAU * 2.0) * 0.24 + sin(p * TAU * 3.0) * 0.12
		"brass":
			return sin(p * TAU) * 0.45 + sin(p * TAU * 2.0) * 0.30 + sin(p * TAU * 3.0) * 0.17 + sin(p * TAU * 4.0) * 0.08
		_:
			return sin(p * TAU)

func _next_noise() -> float:
	_noise_seed = (_noise_seed * 1664525 + 1013904223) & 0x7fffffff
	return (float(_noise_seed % 20001) / 10000.0) - 1.0

func _float_buf_to_wav(buf: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var n := buf.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var s := clampf(buf[i], -0.96, 0.96)
		var v := int(round(s * 32767.0))
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav

# ==============================================================================
# 6 LOOPING RPG SOUNDTRACK THEMES (EXACT MIDI ARRANGEMENTS FROM Wildbound music.ts!)
# ==============================================================================
func _midi_to_hz(midi: int) -> float:
	return 440.0 * pow(2.0, float(midi - 69) / 12.0)

func _get_or_build_bgm(track_name: String) -> AudioStreamWAV:
	if _bgm_cache.has(track_name):
		return _bgm_cache[track_name]
	var cfg := _get_track_def(track_name)
	var bpm: float = float(cfg["bpm"])
	var step_s := 60.0 / bpm / 2.0 # Eighth-note steps matching music.ts
	var melody: Array = cfg["melody"]
	var bass: Array = cfg["bass"]
	var arp: Array = cfg["arp"]
	var perc: String = str(cfg.get("perc", ""))
	var n_steps := melody.size()
	var total_samples := maxi(256, int(round(float(n_steps) * step_s * float(MIX_RATE))))
	var buf := PackedFloat32Array()
	buf.resize(total_samples)

	var lead_wave: String = str(cfg["lead_wave"])
	var bass_wave: String = str(cfg["bass_wave"])
	var arp_wave: String = str(cfg["arp_wave"])
	var lead_vol: float = float(cfg["lead_vol"])
	var bass_vol: float = float(cfg["bass_vol"])
	var arp_vol: float = float(cfg["arp_vol"])

	for s in range(n_steps):
		var start_s := float(s) * step_s
		var m_note: int = int(melody[s])
		if m_note > 0:
			# Sustain across trailing rests for lush singing phrasing!
			var hold := 1
			while s + hold < n_steps and int(melody[s + hold]) == 0 and hold < 3:
				hold += 1
			_mix_bgm_note(buf, total_samples, start_s, step_s * float(hold) * 0.94, _midi_to_hz(m_note), lead_wave, lead_vol, 0.018, 0.25)

		var b_note: int = int(bass[s % bass.size()])
		if b_note > 0:
			_mix_bgm_note(buf, total_samples, start_s, step_s * 1.82, _midi_to_hz(b_note), bass_wave, bass_vol, 0.012, 0.32)

		var a_note: int = int(arp[s % arp.size()])
		if a_note > 0:
			_mix_bgm_note(buf, total_samples, start_s, step_s * 1.15, _midi_to_hz(a_note), arp_wave, arp_vol, 0.008, 0.40)

		if perc == "battle":
			if s % 4 == 0:
				_mix_bgm_kick(buf, total_samples, start_s, 0.24)
			if s % 4 == 2:
				_mix_bgm_snare(buf, total_samples, start_s, 0.14)
			elif s % 2 == 1:
				_mix_bgm_hat(buf, total_samples, start_s, 0.06)
		elif perc == "dramatic":
			# Clean orchestral deep timpani booms (ZERO scratchy white-noise hi-hat/snare static!)
			if s % 8 == 0 or s % 8 == 3 or s % 8 == 6:
				_mix_bgm_timpani(buf, total_samples, start_s, 87.31 if (s % 16 < 8) else 77.78, 0.28)
			elif s % 8 == 4:
				_mix_bgm_timpani(buf, total_samples, start_s, 116.54, 0.18)
		elif perc == "heroic":
			# Clean driving orchestral timpani & tom pulse (ZERO scratchy white-noise hi-hat static!)
			if s % 4 == 0 or s % 8 == 5:
				_mix_bgm_timpani(buf, total_samples, start_s, 73.42, 0.25)
			elif s % 4 == 2:
				_mix_bgm_timpani(buf, total_samples, start_s, 110.0, 0.19)
		elif perc == "route":
			if s % 8 == 0 or s % 8 == 4:
				_mix_bgm_kick(buf, total_samples, start_s, 0.12)
			elif s % 4 == 2:
				_mix_bgm_hat(buf, total_samples, start_s, 0.045)

	# Gentle warm one-pole low-pass polish so melodies sound like cozy storybook acoustics (zero harsh digital buzz!)
	var lp_alpha := 0.38 if track_name == "hearth_cabin" else (0.42 if track_name in ["village", "mystic", "wonder_aftermath"] else (0.48 if track_name in ["rift_omen", "heroic_stand"] else 0.58))
	var prev := 0.0
	for i in range(total_samples):
		prev = lerpf(prev, buf[i], lp_alpha)
		buf[i] = prev * 0.88

	var wav := _float_buf_to_wav(buf, true)
	_bgm_cache[track_name] = wav
	return wav

func _mix_bgm_note(buf: PackedFloat32Array, total_n: int, start_s: float, dur_s: float, hz: float, wave: String, vol: float, atk_s: float, decay_pow: float) -> void:
	var start_i := int(round(start_s * float(MIX_RATE)))
	var count_i := maxi(16, int(round(dur_s * float(MIX_RATE))))
	var atk_n := maxf(1.0, atk_s * float(MIX_RATE))
	var phase := 0.0
	for i in range(count_i):
		var env := minf(1.0, float(i) / atk_n) * pow(maxf(0.0, 1.0 - float(i) / float(count_i)), 0.75 + decay_pow)
		phase = fposmod(phase + hz / float(MIX_RATE), 1.0)
		var idx := (start_i + i) % total_n
		buf[idx] += _sample_wave(wave, phase) * env * vol

func _mix_bgm_kick(buf: PackedFloat32Array, total_n: int, start_s: float, vol: float) -> void:
	var start_i := int(round(start_s * float(MIX_RATE)))
	var count_i := int(0.11 * float(MIX_RATE))
	var phase := 0.0
	for i in range(count_i):
		var u := float(i) / float(count_i)
		var hz := lerpf(135.0, 44.0, pow(u, 0.55))
		phase = fposmod(phase + hz / float(MIX_RATE), 1.0)
		var env := pow(1.0 - u, 1.8)
		buf[(start_i + i) % total_n] += sin(phase * TAU) * env * vol

func _mix_bgm_timpani(buf: PackedFloat32Array, total_n: int, start_s: float, base_hz: float, vol: float) -> void:
	var start_i := int(round(start_s * float(MIX_RATE)))
	var count_i := int(0.26 * float(MIX_RATE))
	var phase := 0.0
	var phase2 := 0.0
	for i in range(count_i):
		var u := float(i) / float(count_i)
		var hz := lerpf(base_hz * 1.28, base_hz, pow(u, 0.35))
		phase = fposmod(phase + hz / float(MIX_RATE), 1.0)
		phase2 = fposmod(phase2 + (hz * 1.5) / float(MIX_RATE), 1.0)
		var atk := minf(1.0, float(i) / (0.008 * float(MIX_RATE)))
		var env := atk * pow(1.0 - u, 2.2)
		var s := sin(phase * TAU) * 0.78 + sin(phase2 * TAU) * 0.22 * pow(1.0 - u, 1.4)
		buf[(start_i + i) % total_n] += s * env * vol

func _mix_bgm_snare(buf: PackedFloat32Array, total_n: int, start_s: float, vol: float) -> void:
	var start_i := int(round(start_s * float(MIX_RATE)))
	var count_i := int(0.095 * float(MIX_RATE))
	var f := 0.0
	for i in range(count_i):
		var u := float(i) / float(count_i)
		f = lerpf(f, _next_noise(), 0.45)
		var env := pow(1.0 - u, 2.2)
		buf[(start_i + i) % total_n] += f * env * vol

func _mix_bgm_hat(buf: PackedFloat32Array, total_n: int, start_s: float, vol: float) -> void:
	var start_i := int(round(start_s * float(MIX_RATE)))
	var count_i := int(0.038 * float(MIX_RATE))
	for i in range(count_i):
		var u := float(i) / float(count_i)
		buf[(start_i + i) % total_n] += _next_noise() * pow(1.0 - u, 2.6) * vol

func _get_track_def(track_name: String) -> Dictionary:
	match track_name:
		"village":
			# Warm pastoral C-major storybook village flute & plucked harp (exact music.ts village theme!)
			return {
				"bpm": 96.0, "lead_wave": "flute", "bass_wave": "sine", "arp_wave": "harp",
				"lead_vol": 0.24, "bass_vol": 0.18, "arp_vol": 0.13, "perc": "",
				"melody": [
					72, 0, 76, 79, 84, 0, 79, 0, 76, 74, 72, 0, 74, 0, 0, 0,
					77, 0, 76, 74, 72, 0, 69, 0, 71, 72, 74, 0, 79, 0, 0, 0,
					84, 0, 81, 79, 76, 0, 74, 72, 74, 76, 79, 0, 76, 0, 0, 0,
					77, 0, 76, 74, 72, 0, 74, 71, 72, 0, 0, 0, 0, 0, 0, 0,
				],
				"bass": [
					48, 0, 0, 0, 55, 0, 0, 0, 57, 0, 0, 0, 55, 0, 0, 0,
					53, 0, 0, 0, 52, 0, 0, 0, 50, 0, 0, 0, 55, 0, 0, 0,
					48, 0, 0, 0, 57, 0, 0, 0, 53, 0, 0, 0, 55, 0, 0, 0,
					53, 0, 0, 0, 55, 0, 0, 0, 48, 0, 0, 0, 48, 0, 0, 0,
				],
				"arp": [
					60, 64, 67, 64, 60, 64, 67, 64, 60, 64, 69, 64, 59, 62, 67, 62,
					60, 65, 69, 65, 60, 64, 67, 64, 62, 65, 69, 65, 59, 62, 67, 62,
				],
			}
		"route":
			# Bright upbeat G-major wilderness hiking theme (exact music.ts route theme!)
			return {
				"bpm": 116.0, "lead_wave": "flute", "bass_wave": "triangle", "arp_wave": "harp",
				"lead_vol": 0.23, "bass_vol": 0.18, "arp_vol": 0.12, "perc": "route",
				"melody": [
					71, 74, 79, 0, 78, 74, 76, 0, 74, 71, 72, 74, 71, 0, 0, 0,
					69, 71, 72, 74, 76, 0, 79, 0, 78, 76, 74, 0, 74, 0, 0, 0,
					79, 0, 81, 79, 76, 74, 76, 0, 74, 71, 72, 74, 79, 0, 0, 0,
					76, 74, 72, 71, 69, 71, 74, 0, 71, 0, 0, 0, 0, 0, 0, 0,
				],
				"bass": [
					55, 0, 59, 0, 62, 0, 59, 0, 52, 0, 55, 0, 59, 0, 55, 0,
					48, 0, 52, 0, 55, 0, 52, 0, 50, 0, 54, 0, 57, 0, 54, 0,
				],
				"arp": [
					62, 67, 71, 67, 62, 67, 71, 67, 60, 64, 67, 64, 62, 66, 69, 66,
				],
			}
		"mystic":
			# Ancient D-Dorian Guildhall / Sanctuary chimes & harp (exact music.ts mystic theme!)
			return {
				"bpm": 84.0, "lead_wave": "harp", "bass_wave": "sine", "arp_wave": "sine",
				"lead_vol": 0.22, "bass_vol": 0.18, "arp_vol": 0.11, "perc": "",
				"melody": [
					74, 0, 0, 77, 81, 0, 79, 0, 76, 0, 74, 0, 72, 0, 0, 0,
					74, 0, 77, 0, 81, 0, 84, 0, 81, 0, 79, 77, 76, 0, 0, 0,
					81, 0, 79, 77, 74, 0, 72, 0, 69, 0, 72, 74, 76, 0, 0, 0,
					77, 0, 76, 74, 72, 0, 74, 0, 74, 0, 0, 0, 0, 0, 0, 0,
				],
				"bass": [
					50, 0, 0, 0, 0, 0, 0, 0, 48, 0, 0, 0, 0, 0, 0, 0,
					45, 0, 0, 0, 0, 0, 0, 0, 50, 0, 0, 0, 0, 0, 0, 0,
				],
				"arp": [
					62, 65, 69, 72, 69, 65, 62, 65, 60, 64, 67, 72, 67, 64, 60, 64,
				],
			}
		"rift_omen":
			# Dark, ominous F-Phrygian / F-Minor tension theme for Rift & Commander Vex ambush!
			return {
				"bpm": 112.0, "lead_wave": "brass", "bass_wave": "saw", "arp_wave": "triangle",
				"lead_vol": 0.23, "bass_vol": 0.22, "arp_vol": 0.11, "perc": "dramatic",
				"melody": [
					65, 0, 0, 66, 65, 0, 63, 0, 61, 0, 60, 0, 60, 0, 0, 0,
					65, 0, 68, 0, 72, 0, 70, 68, 66, 0, 65, 0, 63, 0, 0, 0,
					72, 0, 0, 73, 72, 0, 70, 68, 66, 0, 65, 63, 61, 0, 60, 0,
					65, 0, 66, 65, 63, 0, 61, 60, 53, 0, 0, 0, 60, 0, 0, 0,
				],
				"bass": [
					41, 41, 0, 41, 41, 0, 42, 0, 39, 39, 0, 39, 36, 0, 36, 0,
					41, 41, 0, 41, 44, 0, 42, 0, 37, 37, 0, 37, 36, 0, 39, 0,
				],
				"arp": [
					53, 56, 60, 56, 54, 56, 61, 56, 51, 56, 60, 56, 48, 53, 56, 53,
				],
			}
		"heroic_stand":
			# Soaring, urgent D-Minor -> F-Major anime action theme when Bramblet, Blazeling & Finspark stand up to Vex!
			return {
				"bpm": 144.0, "lead_wave": "brass", "bass_wave": "saw", "arp_wave": "harp",
				"lead_vol": 0.25, "bass_vol": 0.21, "arp_vol": 0.12, "perc": "heroic",
				"melody": [
					74, 0, 77, 81, 86, 0, 84, 81, 82, 0, 81, 79, 77, 0, 81, 0,
					79, 0, 77, 76, 74, 0, 77, 79, 81, 0, 84, 86, 88, 0, 86, 0,
					89, 0, 88, 86, 84, 0, 81, 84, 86, 0, 81, 79, 77, 0, 81, 0,
					82, 81, 79, 77, 79, 81, 84, 86, 81, 0, 0, 0, 86, 0, 0, 0,
				],
				"bass": [
					50, 50, 0, 50, 53, 0, 57, 0, 46, 46, 0, 46, 50, 0, 53, 0,
					48, 48, 0, 48, 52, 0, 55, 0, 45, 45, 0, 45, 49, 0, 52, 0,
				],
				"arp": [
					62, 65, 69, 74, 69, 65, 62, 69, 58, 62, 65, 70, 60, 64, 67, 72,
				],
			}
		"hearth_cabin":
			# Warm rustic D-Major / B-Minor fireside folk ballad for Old Garrick's timber cabin!
			return {
				"bpm": 78.0, "lead_wave": "harp", "bass_wave": "triangle", "arp_wave": "sine",
				"lead_vol": 0.25, "bass_vol": 0.19, "arp_vol": 0.11, "perc": "",
				"melody": [
					66, 0, 69, 74, 73, 0, 69, 0, 67, 0, 66, 64, 62, 0, 0, 0,
					64, 0, 66, 69, 71, 0, 69, 0, 67, 66, 64, 0, 69, 0, 0, 0,
					74, 0, 73, 71, 69, 0, 66, 64, 67, 0, 69, 71, 74, 0, 0, 0,
					71, 0, 69, 67, 66, 0, 64, 61, 62, 0, 0, 0, 0, 0, 0, 0,
				],
				"bass": [
					50, 0, 0, 0, 45, 0, 0, 0, 47, 0, 0, 0, 42, 0, 0, 0,
					43, 0, 0, 0, 50, 0, 0, 0, 45, 0, 0, 0, 45, 0, 0, 0,
					50, 0, 0, 0, 47, 0, 0, 0, 43, 0, 0, 0, 50, 0, 0, 0,
					43, 0, 0, 0, 45, 0, 0, 0, 50, 0, 0, 0, 50, 0, 0, 0,
				],
				"arp": [
					57, 62, 66, 62, 57, 61, 64, 61, 59, 62, 66, 62, 54, 57, 62, 57,
					55, 59, 62, 59, 57, 62, 66, 62, 55, 57, 61, 57, 57, 61, 64, 61,
				],
			}
		"wonder_aftermath":
			# Warm, heartfelt A-Major / F#m shimmering aftermath theme as the 3 Wildkin gather around your glowing stone!
			return {
				"bpm": 86.0, "lead_wave": "flute", "bass_wave": "sine", "arp_wave": "harp",
				"lead_vol": 0.23, "bass_vol": 0.18, "arp_vol": 0.13, "perc": "",
				"melody": [
					73, 0, 76, 81, 80, 0, 76, 0, 74, 0, 73, 71, 69, 0, 0, 0,
					71, 0, 73, 76, 78, 0, 80, 0, 81, 0, 80, 76, 76, 0, 0, 0,
					85, 0, 83, 81, 80, 0, 76, 74, 73, 0, 74, 76, 78, 0, 0, 0,
					80, 0, 78, 76, 73, 0, 71, 0, 69, 0, 0, 0, 0, 0, 0, 0,
				],
				"bass": [
					45, 0, 0, 0, 52, 0, 0, 0, 50, 0, 0, 0, 45, 0, 0, 0,
					47, 0, 0, 0, 49, 0, 0, 0, 50, 0, 0, 0, 52, 0, 0, 0,
				],
				"arp": [
					57, 61, 64, 69, 64, 61, 57, 61, 54, 57, 61, 66, 61, 57, 54, 57,
				],
			}
		"battle_trainer":
			# Driving C-Minor heroic trainer duel with brass & percussion!
			return {
				"bpm": 136.0, "lead_wave": "brass", "bass_wave": "saw", "arp_wave": "triangle",
				"lead_vol": 0.23, "bass_vol": 0.19, "arp_vol": 0.11, "perc": "battle",
				"melody": [
					72, 0, 75, 79, 77, 0, 75, 74, 72, 0, 70, 72, 75, 0, 79, 0,
					80, 0, 79, 77, 75, 0, 74, 72, 74, 0, 77, 79, 82, 0, 79, 0,
					84, 0, 82, 80, 79, 0, 75, 77, 79, 0, 75, 74, 72, 0, 75, 0,
					77, 75, 74, 72, 70, 72, 74, 75, 72, 0, 0, 0, 79, 0, 0, 0,
				],
				"bass": [
					48, 48, 0, 48, 51, 0, 55, 0, 46, 46, 0, 46, 50, 0, 53, 0,
					44, 44, 0, 44, 48, 0, 51, 0, 43, 43, 0, 43, 47, 0, 50, 0,
				],
				"arp": [
					60, 63, 67, 72, 67, 63, 60, 63, 58, 62, 65, 70, 65, 62, 58, 62,
				],
			}
		_:
			# "battle_wild" — Energetic D-Minor Wildkin battle rhythm (exact music.ts battle_wild theme!)
			return {
				"bpm": 132.0, "lead_wave": "brass", "bass_wave": "triangle", "arp_wave": "harp",
				"lead_vol": 0.22, "bass_vol": 0.20, "arp_vol": 0.11, "perc": "battle",
				"melody": [
					74, 0, 77, 81, 79, 0, 77, 76, 74, 0, 72, 74, 77, 0, 81, 0,
					82, 0, 81, 79, 77, 0, 76, 74, 76, 0, 79, 81, 84, 0, 81, 0,
					86, 0, 84, 82, 81, 0, 77, 79, 81, 0, 77, 76, 74, 0, 77, 0,
					79, 77, 76, 74, 72, 74, 76, 77, 74, 0, 0, 0, 81, 0, 0, 0,
				],
				"bass": [
					50, 50, 0, 50, 53, 0, 57, 0, 48, 48, 0, 48, 52, 0, 55, 0,
					46, 46, 0, 46, 50, 0, 53, 0, 45, 45, 0, 45, 49, 0, 52, 0,
				],
				"arp": [
					62, 65, 69, 74, 69, 65, 62, 65, 60, 64, 67, 72, 67, 64, 60, 64,
				],
			}
