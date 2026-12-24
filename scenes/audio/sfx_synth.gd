class_name SfxSynth
extends RefCounted
## Sintetizador procedural de SFX: receita (SfxRecipeData) -> AudioStreamWAV.
## Sem asset externo: senoide com sweep/wobble/harmonicos + ruido filtrado
## deterministico (LCG com seed), envelope percussivo/arpejo/batidas e
## normalizacao de pico (teto 0.89 = -1 dBFS, sem clipping).

const MIX_RATE: int = 22050
const MAX_PEAK: float = 0.89
const LOOP_CROSSFADE_SEC: float = 0.25
const TAIL_FADE_SEC: float = 0.003

static var _made: Dictionary[Variant, AudioStreamWAV] = {}


## The sound under that key, made on the first call only. All of them together take most of
## a second, and the menu and the arena, which use the same ones, would each stand still
## for that long on opening.
static func once(key: Variant, make: Callable) -> AudioStreamWAV:
	if not _made.has(key):
		_made[key] = make.call()
	return _made[key]


static func render(recipe: SfxRecipeData, seed_value: int) -> AudioStreamWAV:
	return once([recipe, seed_value], _render.bind(recipe, seed_value))


static func _render(recipe: SfxRecipeData, seed_value: int) -> AudioStreamWAV:
	var samples: PackedFloat32Array = render_samples(recipe, seed_value)
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		var value: int = int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, value)
	stream.data = data
	if recipe.loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream


static func render_samples(recipe: SfxRecipeData, seed_value: int) -> PackedFloat32Array:
	var frames: int = maxi(1, int(recipe.duration_sec * float(MIX_RATE)))
	var extra: int = int(LOOP_CROSSFADE_SEC * float(MIX_RATE)) if recipe.loop else 0
	var raw: PackedFloat32Array = PackedFloat32Array()
	raw.resize(frames + extra)
	var phases: PackedFloat64Array = PackedFloat64Array()
	phases.resize(maxi(1, recipe.note_count))
	var lcg: int = (seed_value * 2654435761 + 1013904223) & 0xFFFFFFFF
	var noise_lp: float = 0.0
	for i: int in raw.size():
		var t: float = float(i) / float(MIX_RATE)
		var u: float = clampf(t / recipe.duration_sec, 0.0, 1.0)
		lcg = (lcg * 1664525 + 1013904223) & 0xFFFFFFFF
		var white: float = float(lcg >> 8) / 8388608.0 - 1.0
		var coeff: float = lerpf(recipe.noise_lowpass_start, recipe.noise_lowpass_end, u)
		noise_lp += coeff * (white - noise_lp)
		var env: float = _envelope(recipe, t, u)
		var tone: float = _tone(recipe, t, u, phases)
		raw[i] = recipe.tone_amount * tone + recipe.noise_amount * noise_lp * env
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(frames)
	for i: int in frames:
		if extra > 0 and i < extra:
			var fade: float = float(i) / float(extra)
			out[i] = raw[i] * fade + raw[frames + i] * (1.0 - fade)
		else:
			out[i] = raw[i]
	_normalize(out, minf(recipe.peak_target, MAX_PEAK))
	return out


static func peak_of(samples: PackedFloat32Array) -> float:
	var peak: float = 0.0
	for sample: float in samples:
		peak = maxf(peak, absf(sample))
	return peak


static func rms_of(samples: PackedFloat32Array) -> float:
	if samples.is_empty():
		return 0.0
	var sum: float = 0.0
	for sample: float in samples:
		sum += sample * sample
	return sqrt(sum / float(samples.size()))


static func _tone(recipe: SfxRecipeData, t: float, u: float,
		phases: PackedFloat64Array) -> float:
	var base_freq: float = exp(lerpf(log(recipe.freq_start_hz), log(recipe.freq_end_hz), u))
	var wobble_decay: float = 1.0 if recipe.loop else exp(-2.5 * u)
	var wobble: float = 1.0 + recipe.wobble_depth * wobble_decay \
		* sin(TAU * recipe.wobble_hz * t)
	var total: float = 0.0
	for note: int in maxi(1, recipe.note_count):
		var start: float = float(note) * recipe.note_step_sec
		if t < start:
			continue
		var freq: float = base_freq * pow(recipe.note_ratio, float(note)) * wobble
		phases[note] += TAU * freq / float(MIX_RATE)
		var phase: float = phases[note]
		var voice: float = sin(phase) \
			+ recipe.harmonic_amount * sin(2.0 * phase) \
			+ 0.5 * recipe.harmonic_amount * sin(3.0 * phase)
		if recipe.note_count > 1:
			var span: float = maxf(0.05, recipe.duration_sec - start)
			var local_u: float = clampf((t - start) / span, 0.0, 1.0)
			voice *= pow(1.0 - local_u, recipe.decay_power)
		total += voice
	if recipe.note_count > 1:
		return total / sqrt(float(recipe.note_count))
	return total * _envelope(recipe, t, u)


static func _envelope(recipe: SfxRecipeData, t: float, u: float) -> float:
	if recipe.loop:
		return 1.0
	var attack: float = 1.0
	if recipe.attack_sec > 0.0:
		attack = clampf(t / recipe.attack_sec, 0.0, 1.0)
	var tail: float = clampf((recipe.duration_sec - t) / TAIL_FADE_SEC, 0.0, 1.0)
	if recipe.hit_count <= 1:
		return attack * tail * pow(1.0 - u, recipe.decay_power)
	var env: float = 0.0
	var hit_span: float = recipe.hit_interval_sec * 1.7
	for hit: int in recipe.hit_count:
		var hit_t: float = t - float(hit) * recipe.hit_interval_sec
		if hit_t < 0.0:
			continue
		var hit_attack: float = 1.0
		if recipe.attack_sec > 0.0:
			hit_attack = clampf(hit_t / recipe.attack_sec, 0.0, 1.0)
		var hit_env: float = hit_attack \
			* pow(clampf(1.0 - hit_t / hit_span, 0.0, 1.0), recipe.decay_power)
		env = maxf(env, hit_env * (1.0 - 0.18 * float(hit)))
	return env * tail


static func _normalize(samples: PackedFloat32Array, target_peak: float) -> void:
	var peak: float = peak_of(samples)
	if peak <= 0.0001:
		return
	var gain: float = target_peak / peak
	for i: int in samples.size():
		samples[i] = clampf(samples[i] * gain, -MAX_PEAK, MAX_PEAK)
