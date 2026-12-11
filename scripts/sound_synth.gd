extends Node
## Procedural audio synthesizer creating AudioStreamWAV SFX lazily on first use
## so startup is instantaneous (0ms in WebAssembly!) with zero external audio files.

const SAMPLE_RATE := 11025
var _clips: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0

func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)

func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.data = bytes
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	return wav

func _get_or_build_clip(clip_name: String) -> AudioStreamWAV:
	if _clips.has(clip_name):
		return _clips[clip_name]
	var wav: AudioStreamWAV = null
	match clip_name:
		"meow": wav = _synth_meow(520.0, 0.34)
		"meow_high": wav = _synth_meow(690.0, 0.28)
		"meow_low": wav = _synth_meow(380.0, 0.38)
		"purr": wav = _synth_purr(0.45)
		"chirp": wav = _synth_chirp()
		"jump": wav = _synth_sweep(210.0, 560.0, 0.16, 0.45)
		"tuck": wav = _synth_sweep(420.0, 170.0, 0.13, 0.35)
		"grab": wav = _synth_two_tone(440.0, 660.0, 0.11, 0.35)
		"throw": wav = _synth_sweep(520.0, 220.0, 0.14, 0.38)
		"switch_on": wav = _synth_two_tone(330.0, 587.0, 0.13, 0.42)
		"switch_off": wav = _synth_two_tone(440.0, 260.0, 0.13, 0.36)
		"valve": wav = _synth_valve()
		"door_open": wav = _synth_arpeggio([261.6, 329.6, 392.0, 523.2], 0.08, 0.42)
		"rescue": wav = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.085, 0.48)
		"celebration": wav = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5, 1567.98], 0.10, 0.50)
		"bonk": wav = _synth_sweep(290.0, 110.0, 0.22, 0.55)
		"laser_click": wav = _synth_sweep(1200.0, 900.0, 0.05, 0.22)
		"thud": wav = _synth_sweep(145.0, 55.0, 0.10, 0.38)
		"water": wav = _synth_water_splash()
	if wav != null:
		_clips[clip_name] = wav
	return wav

func _synth_meow(base_freq: float, dur: float) -> AudioStreamWAV:
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var f := base_freq * (0.85 + 0.45 * sin(t * PI) - 0.18 * t)
		var env := sin(minf(t * 7.0, 1.0) * PI * 0.5) * pow(1.0 - t, 1.15)
		phase += TAU * f / SAMPLE_RATE
		buf[i] = (sin(phase) * 0.65 + sin(phase * 2.0) * 0.35) * env * 0.42
	return _make_wav(buf)

func _synth_purr(dur: float) -> AudioStreamWAV:
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var nt := float(i) / float(n)
		var env := sin(nt * PI)
		var trill := 0.5 + 0.5 * sin(TAU * 26.0 * t)
		buf[i] = sin(TAU * 92.0 * t) * trill * env * 0.35
	return _make_wav(buf)

func _synth_chirp() -> AudioStreamWAV:
	var n := int(0.28 * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var f := 580.0 + 480.0 * sin(t * PI * 1.15) + 90.0 * sin(t * TAU * 7.0)
		var env := sin(minf(t * 8.0, 1.0) * PI * 0.5) * (1.0 - t * 0.85)
		phase += TAU * f / SAMPLE_RATE
		buf[i] = sin(phase) * env * 0.40
	return _make_wav(buf)

func _synth_sweep(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var f := lerpf(f0, f1, t)
		var env := (1.0 - t) * minf(t * 18.0, 1.0)
		phase += TAU * f / SAMPLE_RATE
		buf[i] = sin(phase) * env * amp
	return _make_wav(buf)

func _synth_two_tone(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var f := f0 if t < 0.45 else f1
		var env := (1.0 - t) * minf(t * 25.0, 1.0)
		phase += TAU * f / SAMPLE_RATE
		buf[i] = sin(phase) * env * amp
	return _make_wav(buf)

func _synth_arpeggio(freqs: Array, step_dur: float, amp: float) -> AudioStreamWAV:
	var total_dur := freqs.size() * step_dur + 0.18
	var n := int(total_dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for note_idx in range(freqs.size()):
		var start_s := int(note_idx * step_dur * SAMPLE_RATE)
		var note_len := int((step_dur + 0.16) * SAMPLE_RATE)
		var f: float = freqs[note_idx]
		for j in range(note_len):
			var idx := start_s + j
			if idx >= n:
				break
			var nt := float(j) / float(note_len)
			var env := minf(nt * 20.0, 1.0) * pow(1.0 - nt, 1.8)
			var t := float(j) / float(SAMPLE_RATE)
			buf[idx] = clampf(buf[idx] + sin(TAU * f * t) * env * amp, -0.95, 0.95)
	return _make_wav(buf)

func _synth_valve() -> AudioStreamWAV:
	var n := int(0.30 * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var f := 180.0 + 130.0 * sin(t * TAU * 3.0)
		phase += TAU * f / SAMPLE_RATE
		buf[i] = (sin(phase) * 0.6 + sin(phase * 2.7) * 0.4) * sin(t * PI) * 0.36
	return _make_wav(buf)

func _synth_water_splash() -> AudioStreamWAV:
	var n := int(0.25 * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var prev := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		prev = lerpf(prev, rng.randf_range(-1.0, 1.0), 0.22)
		buf[i] = prev * pow(1.0 - t, 1.6) * minf(t * 15.0, 1.0) * 0.45
	return _make_wav(buf)

func play_sfx(clip_name: String, pitch_scale: float = 1.0, volume_db: float = -4.0) -> void:
	if _pool.is_empty():
		return
	var stream := _get_or_build_clip(clip_name)
	if stream == null:
		return
	var p := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stop()
	p.stream = stream
	p.pitch_scale = clampf(pitch_scale, 0.45, 2.2)
	p.volume_db = volume_db
	p.play()
