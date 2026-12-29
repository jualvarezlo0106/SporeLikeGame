extends Node

const SAMPLE_RATE: int = 22050

var _streams: Dictionary[StringName, AudioStreamWAV] = {}
var _sfx_player: AudioStreamPlayer = null
var _ambient_player: AudioStreamPlayer = null
var _muted: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_streams()

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "SFXPlayer"
	_sfx_player.bus = &"SFX"
	_sfx_player.max_polyphony = 6
	add_child(_sfx_player)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientPlayer"
	_ambient_player.bus = &"Ambient"
	_ambient_player.stream = _streams.get(&"ambient_water", null)
	add_child(_ambient_player)
	if _ambient_player.stream != null:
		_ambient_player.play()


func _exit_tree() -> void:
	if _ambient_player != null:
		_ambient_player.stop()
		_ambient_player.stream = null
	if _sfx_player != null:
		_sfx_player.stop()
		_sfx_player.stream = null
	_streams.clear()


func play_sfx(sfx_name: StringName, pitch_jitter: float = 0.06) -> void:
	if _muted or _sfx_player == null:
		return
	var stream: AudioStreamWAV = _streams.get(sfx_name, null)
	if stream == null:
		return
	_sfx_player.stream = stream
	_sfx_player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	_sfx_player.play()


func set_muted(muted: bool) -> void:
	_muted = muted
	var master_idx: int = AudioServer.get_bus_index(&"Master")
	if master_idx != -1:
		AudioServer.set_bus_mute(master_idx, _muted)


func is_muted() -> bool:
	return _muted


func set_bus_volume(bus_name: StringName, value_0_to_1: float) -> void:
	var bus: int = AudioServer.get_bus_index(bus_name)
	if bus == -1:
		push_error("No audio bus named %s" % str(bus_name))
		return
	var clamped: float = clampf(value_0_to_1, 0.0, 1.0)
	AudioServer.set_bus_mute(bus, clamped <= 0.0)
	if clamped > 0.0:
		AudioServer.set_bus_volume_linear(bus, clamped)


func get_available_sfx_names() -> Array[StringName]:
	var names: Array[StringName] = []
	for key: StringName in _streams.keys():
		if key != &"ambient_water":
			names.append(key)
	return names


func _build_streams() -> void:
	_streams[&"eat"] = _synth_sweep(340.0, 620.0, 0.11, 0.42)
	_streams[&"dash"] = _synth_noise_sweep(0.18, 0.30, 520.0, 180.0)
	_streams[&"hit"] = _synth_sweep(190.0, 82.0, 0.14, 0.50)
	_streams[&"kill"] = _synth_double_tone(240.0, 480.0, 0.22, 0.46)
	_streams[&"toxin"] = _synth_noise_sweep(0.32, 0.28, 900.0, 260.0)
	_streams[&"mutate"] = _synth_double_tone(420.0, 660.0, 0.16, 0.38)
	_streams[&"refund"] = _synth_sweep(540.0, 320.0, 0.12, 0.34)
	_streams[&"evolve_ready"] = _synth_arpeggio([392.0, 493.88, 587.33, 783.99], 0.09, 0.40)
	_streams[&"ambient_water"] = _synth_ambient_water(2.4)


func _pack_pcm16(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var count: int = samples.size()
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i: int in count:
		var s: int = clampi(int(roundf(samples[i] * 32767.0)), -32768, 32767)
		data.encode_s16(i * 2, s)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	return wav


func _synth_sweep(f0: float, f1: float, duration: float, gain: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * duration)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in count:
		var t: float = float(i) / float(maxi(1, count - 1))
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = sin(t * PI) * (1.0 - t * 0.25)
		samples[i] = sin(phase) * env * gain
	return _pack_pcm16(samples)


func _synth_double_tone(f0: float, f1: float, duration: float, gain: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * duration)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase_a: float = 0.0
	var phase_b: float = 0.0
	for i: int in count:
		var t: float = float(i) / float(maxi(1, count - 1))
		var active_f: float = f0 if t < 0.45 else f1
		phase_a += TAU * active_f / float(SAMPLE_RATE)
		phase_b += TAU * (active_f * 1.5) / float(SAMPLE_RATE)
		var env: float = sin(t * PI)
		samples[i] = (sin(phase_a) * 0.7 + sin(phase_b) * 0.3) * env * gain
	return _pack_pcm16(samples)


func _synth_arpeggio(freqs: Array[float], note_dur: float, gain: float) -> AudioStreamWAV:
	var note_samples: int = int(SAMPLE_RATE * note_dur)
	var total: int = note_samples * freqs.size()
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(total)
	var phase: float = 0.0
	for n: int in freqs.size():
		var f: float = freqs[n]
		for i: int in note_samples:
			var t: float = float(i) / float(maxi(1, note_samples - 1))
			phase += TAU * f / float(SAMPLE_RATE)
			var env: float = sin(t * PI)
			samples[n * note_samples + i] = sin(phase) * env * gain
	return _pack_pcm16(samples)


func _synth_noise_sweep(duration: float, gain: float, f0: float, f1: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * duration)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9001
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in count:
		var t: float = float(i) / float(maxi(1, count - 1))
		var noise: float = rng.randf_range(-1.0, 1.0)
		var cutoff: float = lerpf(0.28, 0.08, t)
		lp = lerpf(lp, noise, cutoff)
		phase += TAU * lerpf(f0, f1, t) / float(SAMPLE_RATE)
		var env: float = sin(t * PI)
		samples[i] = (lp * 0.7 + sin(phase) * 0.3) * env * gain
	return _pack_pcm16(samples)


func _synth_ambient_water(duration: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * duration)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in count:
		var t: float = float(i) / float(count)
		# Frecuencias enteras por ciclo para loop perfecto sin chasquidos
		var low: float = sin(TAU * 2.0 * t * 35.0) * 0.14
		var mid: float = sin(TAU * 2.0 * t * 52.0 + sin(TAU * 2.0 * t * 1.5)) * 0.07
		var shimmer: float = sin(TAU * 2.0 * t * 105.0) * (0.025 + 0.015 * sin(TAU * 2.0 * t * 2.0))
		samples[i] = (low + mid + shimmer) * 0.35
	return _pack_pcm16(samples, true)
