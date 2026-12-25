class_name SoundBank
extends RefCounted
## Every sound is generated here from filtered noise and simple tones. Replace any of
## them by placing a file with the same name in the pack's audio folder.

const RATE := 22050
var sounds: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func build(pack_root: String) -> void:
	_rng.seed = 99
	sounds.rain = _loop(_noise(3.0, 0.55, 0.12, 0.0))
	sounds.roof = _loop(_drops(3.0, 420, 0.5))
	sounds.river = _loop(_river(4.0))
	sounds.wind = _loop(_wind(6.0))
	sounds.fire = _loop(_crackle(4.0))
	sounds.radio = _loop(_radio(4.0))
	sounds.engine = _loop(_engine(2.0))
	sounds.spring = _loop(_drops(3.0, 60, 0.8))
	sounds.slide = _once(_rumble(4.5))
	sounds.stall = _once(_stall())
	sounds.step_road = _once(_step(0.09, 0.6, 0.5))
	sounds.step_mud = _once(_step(0.16, 0.16, 0.75))
	sounds.step_forest = _once(_step(0.13, 0.3, 0.45))
	sounds.step_rock = _once(_step(0.07, 0.75, 0.5))
	sounds.step_water = _once(_step(0.26, 0.5, 0.8))
	sounds.page = _once(_step(0.2, 0.85, 0.2))
	sounds.wood = _once(_step(0.12, 0.1, 1.3))
	sounds.drink = _once(_step(0.35, 0.2, 0.6))
	sounds.bird = _once(_bird())
	sounds.learn = _once(_chime())
	for name in sounds.keys():
		for ext in ["ogg", "wav"]:
			var path := "%s/audio/%s.%s" % [pack_root, name, ext]
			if ResourceLoader.exists(path):
				sounds[name] = load(path)


func _buffer(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


## One-pole filtered noise. `bright` near 1 keeps the hiss, near 0 leaves only rumble.
func _noise(seconds: float, bright: float, gain: float, low_cut: float) -> PackedFloat32Array:
	var b := _buffer(seconds)
	var y := 0.0
	var slow := 0.0
	for i in b.size():
		y += (_rng.randf_range(-1, 1) - y) * bright
		slow += (y - slow) * low_cut
		b[i] = (y - slow) * gain
	return b


func _river(seconds: float) -> PackedFloat32Array:
	var low := _noise(seconds, 0.06, 1.0, 0.004)
	var high := _noise(seconds, 0.35, 0.22, 0.05)
	for i in low.size():
		var t := i / float(low.size()) * TAU
		low[i] = low[i] * (0.85 + 0.15 * sin(t * 3.0)) + high[i] * (0.7 + 0.3 * sin(t * 5.0 + 1.0))
	return low


func _wind(seconds: float) -> PackedFloat32Array:
	var b := _noise(seconds, 0.035, 1.5, 0.003)
	for i in b.size():
		var t := i / float(b.size()) * TAU
		b[i] *= 0.55 + 0.3 * sin(t) + 0.15 * sin(t * 3.0 + 2.0)
	return b


func _drops(seconds: float, per_second: int, gain: float) -> PackedFloat32Array:
	var b := _noise(seconds, 0.3, 0.03, 0.02)
	for d in int(seconds * per_second):
		var at := _rng.randi_range(0, b.size() - 1)
		var freq := _rng.randf_range(500, 2600)
		var loud := _rng.randf() * _rng.randf() * gain
		for k in 260:
			b[(at + k) % b.size()] += sin(k * freq * TAU / RATE) * loud * exp(-k / 45.0)
	return b


func _crackle(seconds: float) -> PackedFloat32Array:
	var b := _noise(seconds, 0.05, 0.5, 0.01)
	for c in int(seconds * 14):
		var at := _rng.randi_range(0, b.size() - 1)
		var loud := _rng.randf() * 0.7
		for k in 150:
			b[(at + k) % b.size()] += _rng.randf_range(-1, 1) * loud * exp(-k / 22.0)
	return b


func _radio(seconds: float) -> PackedFloat32Array:
	var b := _noise(seconds, 0.7, 0.12, 0.25)
	var notes := [392.0, 440.0, 523.0, 440.0, 349.0, 392.0, 330.0, 294.0]
	for i in b.size():
		var t := i / float(RATE)
		var f: float = notes[int(t * 2.0) % notes.size()]
		var fade := 0.5 + 0.5 * sin(t / seconds * TAU * 2.0)
		b[i] += signf(sin(t * f * TAU)) * 0.035 * fade * exp(-fmod(t, 0.5) * 3.0)
	return b


func _engine(seconds: float) -> PackedFloat32Array:
	var b := _noise(seconds, 0.05, 0.4, 0.01)
	for i in b.size():
		var t := i / float(RATE)
		b[i] += (sin(t * 27.0 * TAU) + 0.6 * sin(t * 54.0 * TAU) + 0.3 * sin(t * 81.0 * TAU)) * 0.16
	return b


func _rumble(seconds: float) -> PackedFloat32Array:
	var b := _noise(seconds, 0.03, 4.5, 0.002)
	for i in b.size():
		var t := i / float(b.size())
		b[i] = clampf(b[i] * smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.45, 1.0, t)), -0.95, 0.95)
	return b


func _stall() -> PackedFloat32Array:
	var b := _buffer(1.6)
	var phase := 0.0
	for i in b.size():
		var t := i / float(b.size())
		phase += lerpf(27.0, 4.0, t) / RATE
		b[i] = (sin(phase * TAU) + 0.5 * sin(phase * 2.0 * TAU)) * 0.35 * (1.0 - t) * (0.6 + 0.4 * sin(t * 50.0))
	return b


func _step(seconds: float, bright: float, gain: float) -> PackedFloat32Array:
	var b := _noise(seconds, bright, gain, 0.02)
	for i in b.size():
		var t := i / float(b.size())
		b[i] *= smoothstep(0.0, 0.06, t) * exp(-t * 5.0)
	return b


func _bird() -> PackedFloat32Array:
	var b := _buffer(1.5)
	var phase := 0.0
	for i in b.size():
		var t := i / float(RATE)
		var part := fmod(t, 0.5)
		phase += (2300.0 - part * 1500.0) / RATE
		b[i] = sin(phase * TAU) * 0.2 * smoothstep(0.0, 0.03, part) * (1.0 - smoothstep(0.16, 0.26, part))
	return b


func _chime() -> PackedFloat32Array:
	var b := _buffer(1.4)
	for i in b.size():
		var t := i / float(RATE)
		b[i] = (sin(t * 523.25 * TAU) * exp(-t * 4.0) + sin(t * 784.0 * TAU) * exp(-t * 5.0) * smoothstep(0.09, 0.11, t)) * 0.13
	return b


func _once(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav


## Crossfades the tail into the head so the loop has no click.
func _loop(samples: PackedFloat32Array) -> AudioStreamWAV:
	var fade := int(RATE * 0.25)
	var n := samples.size() - fade
	for i in fade:
		var t := i / float(fade)
		samples[i] = samples[i] * sqrt(t) + samples[n + i] * sqrt(1.0 - t)
	var wav := _once(samples.slice(0, n))
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n
	return wav
