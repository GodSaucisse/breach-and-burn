extends Node
## Sound effects (pooled players). Buses: Master, Music, SFX, Voice, UI.
##
## Every sound is looked up first as a file in res://assets/audio/sfx/<name>.(ogg|wav),
## so placeholders can be replaced without touching code. Otherwise a procedural
## placeholder sound is synthesized at startup.

const SFX_DIR: String = "res://assets/audio/sfx/"
const RATE: int = 22050

var _streams: Dictionary = {}
var _players_2d: Array[AudioStreamPlayer] = []
var _players_3d: Array[AudioStreamPlayer3D] = []
var _next_2d: int = 0
var _next_3d: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in 16:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_players_2d.append(p)
	for i: int in 24:
		var p3: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		p3.bus = &"SFX"
		p3.unit_size = 6.0
		p3.max_distance = 80.0
		add_child(p3)
		_players_3d.append(p3)
	_build_placeholders()


## Plays an interface sound (UI bus).
func play_ui(sound: StringName, volume_db: float = 0.0) -> void:
	play(sound, volume_db, 0.0, &"UI")


## Plays a non-positional sound.
func play(sound: StringName, volume_db: float = 0.0, pitch_variation: float = 0.06, bus: StringName = &"SFX") -> void:
	var stream: AudioStream = _stream_for(sound)
	if stream == null:
		return
	var p: AudioStreamPlayer = _players_2d[_next_2d]
	_next_2d = (_next_2d + 1) % _players_2d.size()
	p.bus = bus
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	p.play()


## Plays a sound at a world position.
func play_3d(sound: StringName, pos: Vector3, volume_db: float = 0.0, pitch_variation: float = 0.08) -> void:
	var stream: AudioStream = _stream_for(sound)
	if stream == null:
		return
	var p: AudioStreamPlayer3D = _players_3d[_next_3d]
	_next_3d = (_next_3d + 1) % _players_3d.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	p.global_position = pos
	p.play()


func _stream_for(sound: StringName) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	return null


# --- Procedural placeholders -------------------------------------------------

func _build_placeholders() -> void:
	var defs: Dictionary = {
		&"shot_pistol": func() -> AudioStreamWAV: return _noise_shot(0.2, 26.0, 0.5, 170.0, 0.6),
		&"shot_rifle": func() -> AudioStreamWAV: return _noise_shot(0.18, 30.0, 0.55, 120.0, 0.7),
		&"shot_shotgun": func() -> AudioStreamWAV: return _noise_shot(0.45, 11.0, 0.35, 75.0, 0.9),
		&"shot_sniper": func() -> AudioStreamWAV: return _noise_shot(0.7, 8.0, 0.6, 58.0, 1.0),
		&"enemy_shot": func() -> AudioStreamWAV: return _noise_shot(0.16, 30.0, 0.28, 220.0, 0.4),
		&"explosion": func() -> AudioStreamWAV: return _noise_shot(1.0, 4.5, 0.1, 45.0, 1.0),
		&"hit": func() -> AudioStreamWAV: return _tone(1700.0, 1600.0, 0.05, 60.0, 0.5),
		&"hit_crit": func() -> AudioStreamWAV: return _tone(2400.0, 2900.0, 0.09, 35.0, 0.55),
		&"kill": func() -> AudioStreamWAV: return _two_tone(900.0, 1500.0, 0.07, 0.55),
		&"hurt": func() -> AudioStreamWAV: return _noise_shot(0.2, 18.0, 0.15, 160.0, 0.9),
		&"empty": func() -> AudioStreamWAV: return _noise_shot(0.04, 120.0, 0.9, 900.0, 0.3),
		&"reload": func() -> AudioStreamWAV: return _clicks([0.0, 0.2], 0.35),
		&"weapon_draw": func() -> AudioStreamWAV: return _clicks([0.0, 0.08], 0.2),
		&"dash": func() -> AudioStreamWAV: return _whoosh(0.28, false),
		&"spawn": func() -> AudioStreamWAV: return _whoosh(0.6, true),
		&"mantle": func() -> AudioStreamWAV: return _whoosh(0.15, false),
		&"land": func() -> AudioStreamWAV: return _noise_shot(0.12, 30.0, 0.08, 70.0, 0.5),
		&"step": func() -> AudioStreamWAV: return _noise_shot(0.09, 45.0, 0.12, 95.0, 0.55),
		&"step_metal": func() -> AudioStreamWAV: return _noise_shot(0.12, 28.0, 0.55, 260.0, 0.45),
		&"step_soft": func() -> AudioStreamWAV: return _noise_shot(0.1, 35.0, 0.06, 70.0, 0.4),
		&"windup": func() -> AudioStreamWAV: return _tone(320.0, 950.0, 0.5, 2.0, 0.35),
		&"door": func() -> AudioStreamWAV: return _noise_shot(0.8, 4.0, 0.04, 48.0, 0.8),
		&"pickup": func() -> AudioStreamWAV: return _arpeggio([660.0, 880.0, 1320.0], 0.06, 0.4),
		&"room_clear": func() -> AudioStreamWAV: return _arpeggio([523.0, 659.0, 784.0, 1046.0], 0.09, 0.4),
		&"boss_roar": func() -> AudioStreamWAV: return _noise_shot(1.2, 2.5, 0.06, 70.0, 1.0),
		&"coin": func() -> AudioStreamWAV: return _two_tone(1320.0, 1980.0, 0.05, 0.35),
		&"zap": func() -> AudioStreamWAV: return _noise_shot(0.2, 15.0, 0.95, 2400.0, 0.3),
		&"throw": func() -> AudioStreamWAV: return _whoosh(0.2, false),
		&"buy": func() -> AudioStreamWAV: return _arpeggio([880.0, 1320.0], 0.07, 0.4),
		&"deny": func() -> AudioStreamWAV: return _tone(220.0, 180.0, 0.18, 8.0, 0.4),
		&"perk": func() -> AudioStreamWAV: return _arpeggio([523.0, 784.0, 1046.0, 1568.0], 0.07, 0.4),
	}
	for key: StringName in defs:
		var path: String = _find_file(key)
		if path != "":
			_streams[key] = load(path)
		else:
			var gen: Callable = defs[key]
			_streams[key] = gen.call()
	# Any other file in the sfx folder is available by its name too.
	for f: String in ResourceLoader.list_directory(SFX_DIR):
		var base: StringName = StringName(f.get_basename())
		if not _streams.has(base) and (f.ends_with(".ogg") or f.ends_with(".wav")):
			_streams[base] = load(SFX_DIR + f)


# --- Music --------------------------------------------------------------------------------

const MUSIC_DIR: String = "res://assets/audio/music/"
const MUSIC_FADE: float = 1.5

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_current: StringName = &""
var _music_tween: Tween


## Crossfades to a music track (menu, explore, combat, boss). Empty name = silence.
func play_music(track: StringName) -> void:
	if track == _music_current:
		return
	_music_current = track
	if _music_a == null:
		_music_a = _make_music_player()
		_music_b = _make_music_player()
	var old: AudioStreamPlayer = _music_a
	var new: AudioStreamPlayer = _music_b
	_music_a = new
	_music_b = old
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	if old.playing:
		_music_tween.tween_property(old, "volume_db", -60.0, MUSIC_FADE)
		_music_tween.chain().tween_callback(old.stop)
	if track == &"":
		return
	var stream: AudioStream = _music_stream(track)
	if stream == null:
		return
	new.stream = stream
	new.volume_db = -40.0
	new.play()
	_music_tween.tween_property(new, "volume_db", 0.0, MUSIC_FADE)


func _make_music_player() -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = &"Music"
	add_child(p)
	# Loop by restarting (works for every format).
	p.finished.connect(func() -> void:
		if p == _music_a:
			p.play())
	return p


func _music_stream(track: StringName) -> AudioStream:
	for ext: String in ["ogg", "mp3", "wav"]:
		var path: String = "%s%s.%s" % [MUSIC_DIR, track, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return null


func _find_file(sound: StringName) -> String:
	for ext: String in ["ogg", "wav"]:
		var path: String = "%s%s.%s" % [SFX_DIR, sound, ext]
		if ResourceLoader.exists(path):
			return path
	return ""


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var s: AudioStreamWAV = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


## Gunshot-like: low-passed noise burst + pitched-down thump.
func _noise_shot(dur: float, decay: float, cutoff: float, thump_freq: float, thump_amt: float) -> AudioStreamWAV:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		lp += cutoff * (randf_range(-1.0, 1.0) - lp)
		var f: float = thump_freq * maxf(0.3, 1.0 - t * 2.0)
		phase += TAU * f / RATE
		var thump: float = sin(phase) * exp(-t * decay * 0.5) * thump_amt
		var attack: float = minf(1.0, t * 400.0)
		out[i] = (lp * 1.8 + thump) * exp(-t * decay) * attack * 0.8
	return _make_wav(out)


func _tone(f0: float, f1: float, dur: float, decay: float, vol: float) -> AudioStreamWAV:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		phase += TAU * lerpf(f0, f1, t / dur) / RATE
		var env: float = exp(-t * decay) * minf(1.0, t * 800.0) * minf(1.0, (dur - t) * 200.0)
		out[i] = sin(phase) * env * vol
	return _make_wav(out)


func _two_tone(f0: float, f1: float, step: float, vol: float) -> AudioStreamWAV:
	var n: int = int(step * 2.0 * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var f: float = f0 if t < step else f1
		phase += TAU * f / RATE
		var local_t: float = fmod(t, step)
		out[i] = (sin(phase) + 0.3 * sin(phase * 2.0)) * exp(-local_t * 25.0) * vol
	return _make_wav(out)


func _clicks(times: Array, dur: float) -> AudioStreamWAV:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / RATE
		var v: float = 0.0
		for ct: float in times:
			if t >= ct:
				v += randf_range(-1.0, 1.0) * exp(-(t - ct) * 150.0)
		out[i] = v * 0.6
	return _make_wav(out)


func _whoosh(dur: float, reverse: bool) -> AudioStreamWAV:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var p: float = t / dur
		if reverse:
			p = 1.0 - p
		var cutoff: float = lerpf(0.05, 0.35, p)
		lp += cutoff * (randf_range(-1.0, 1.0) - lp)
		out[i] = lp * sin(PI * t / dur) * 1.4
	return _make_wav(out)


func _arpeggio(freqs: Array, step: float, vol: float) -> AudioStreamWAV:
	var n: int = int(step * freqs.size() * RATE + 0.15 * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / RATE
		var v: float = 0.0
		for k: int in freqs.size():
			var st: float = k * step
			if t >= st:
				var lt: float = t - st
				v += sin(TAU * float(freqs[k]) * lt) * exp(-lt * 14.0)
		out[i] = v * vol * 0.5
	return _make_wav(out)
