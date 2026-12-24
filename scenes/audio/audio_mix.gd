class_name AudioMix
extends Node
## Mixagem nao-3D do juice sonoro: buses (SFX/Ambience/Music/UI/Voice
## -> Master), pool de UI e camadas procedurais leves de ambiencia +
## musica (sem asset externo, geradas uma vez por jogo aberto).
## Arvore: AudioDirector > AudioMix > AmbienceLoop + MusicLoop +
## UiPool (4x AudioStreamPlayer). O layout persistido vive em
## assets/audio/default_bus_layout.tres; ensure_buses() e a rede de
## seguranca p/ cena/teste sem o layout carregado.

const MIX_RATE: int = 22050
const BUS_VOLUMES: Dictionary = {&"SFX": -2.0, &"Ambience": -6.0,
		&"Music": -8.0, &"UI": -4.0, &"Voice": -2.0}
const UI_POOL_SIZE: int = 4

var _ui_pool: Array[AudioStreamPlayer] = []
var _next_ui: int = 0
var _ambience: AudioStreamPlayer = null
var _music: AudioStreamPlayer = null
var _intensity: float = 0.0  # 0 calmo .. 1 voo/turbo (sobe a musica)
var _fade: float = 0.0
var _built: bool = false


## Cria os buses que faltarem (idempotente; nao mexe nos existentes).
static func ensure_buses() -> void:
	for bus_name: StringName in BUS_VOLUMES.keys():
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		var index: int = AudioServer.bus_count
		AudioServer.add_bus(index)
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")
		AudioServer.set_bus_volume_db(index, float(BUS_VOLUMES[bus_name]))


## Monta UI pool + beds e comeca a tocar (fade-in no _process).
func setup(beds_enabled: bool = true) -> void:
	if _built:
		return
	_built = true
	ensure_buses()
	for i: int in UI_POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "UiPlayer%d" % i
		player.bus = &"UI"
		add_child(player)
		_ui_pool.append(player)
	_ambience = _make_bed_player("AmbienceLoop", &"Ambience",
			SfxSynth.once(&"ambience", _render_ambience))
	_music = _make_bed_player("MusicLoop", &"Music",
			SfxSynth.once(&"music", _render_music))
	if beds_enabled:
		_ambience.play()
		_music.play()
	set_process(true)


func _make_bed_player(player_name: String, bus: StringName,
		stream: AudioStreamWAV) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = player_name
	player.bus = bus
	player.stream = stream
	player.volume_db = -60.0
	add_child(player)
	return player


## UI nao-espacial (clique/negacao/confirmacao): pool proprio no bus UI.
func play_ui(stream: AudioStreamWAV, volume_db: float, pitch: float) -> bool:
	if not _built or stream == null or _ui_pool.is_empty():
		return false
	var player: AudioStreamPlayer = _ui_pool[_next_ui]
	_next_ui = (_next_ui + 1) % _ui_pool.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = clampf(pitch, 0.5, 1.8)
	player.play()
	return true


## Intensidade da cena (voo/turbo): musica sobe um pouco, sem dominar.
func set_intensity(value: float) -> void:
	_intensity = clampf(value, 0.0, 1.0)


func beds_playing() -> bool:
	return _ambience != null and _music != null \
			and _ambience.playing and _music.playing


func _process(delta: float) -> void:
	if _ambience == null or _music == null:
		return
	_fade = minf(_fade + delta * 0.35, 1.0)
	var fade_db: float = linear_to_db(maxf(_fade, 0.001))
	_ambience.volume_db = -27.0 + 3.0 * _intensity + fade_db
	_music.volume_db = -24.0 + 6.0 * _intensity + fade_db
	_music.pitch_scale = 1.0 + 0.03 * _intensity


# --- Sintese das camadas (loops com crossfade na emenda) --------------------

## Mercado pos-apocaliptico calmo: ruido filtrado com swell lento +
## zumbido eletrico grave (100/200 Hz) bem baixo. Loop de 6 s.
func _render_ambience() -> AudioStreamWAV:
	var frames: int = MIX_RATE * 6
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(frames)
	var lcg: int = 987654321
	var noise_lp: float = 0.0
	for i: int in frames:
		var t: float = float(i) / float(MIX_RATE)
		lcg = (lcg * 1664525 + 1013904223) & 0xFFFFFFFF
		var white: float = float(lcg >> 8) / 8388608.0 - 1.0
		var coeff: float = 0.05 + 0.03 * (0.5 + 0.5 * sin(TAU * t / 6.0))
		noise_lp += coeff * (white - noise_lp)
		var swell: float = 0.75 + 0.25 * sin(TAU * t / 6.0 + 1.2)
		var hum: float = 0.10 * sin(TAU * 100.0 * t) \
				+ 0.04 * sin(TAU * 200.0 * t)
		samples[i] = (noise_lp * 1.6 * swell + hum) * 0.5
	return _to_loop_stream(samples, 0.45)


## Musica leve: pad de acordes (Am7-Fmaj7-Cmaj7-G6, 2 s cada) +
## arpejo dedilhado pentatonico por cima. Loop de 8 s, pico contido.
func _render_music() -> AudioStreamWAV:
	var chords: Array = [
		[220.0, 261.63, 329.63, 392.0], [174.61, 220.0, 261.63, 329.63],
		[261.63, 329.63, 392.0, 493.88], [196.0, 246.94, 293.66, 329.63]]
	var frames: int = MIX_RATE * 8
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(frames)
	for i: int in frames:
		var t: float = float(i) / float(MIX_RATE)
		var chord_index: int = int(t / 2.0) % chords.size()
		var chord: Array = chords[chord_index] as Array
		var local: float = fmod(t, 2.0)
		var pad_env: float = sin(PI * clampf(local / 2.0, 0.0, 1.0))
		var value: float = 0.0
		for note: Variant in chord:
			value += sin(TAU * float(note) * t) * 0.16 * pad_env
		# Dedilhado: uma nota do acorde a cada 0.5 s, decay exponencial.
		var step: int = int(t / 0.5)
		var step_t: float = t - float(step) * 0.5
		var pluck_freq: float = float(chord[step % chord.size()]) * 2.0
		value += sin(TAU * pluck_freq * step_t) * 0.22 \
				* exp(-5.0 * step_t)
		samples[i] = value
	return _to_loop_stream(samples, 0.5)


## Normaliza o pico, costura a emenda (crossfade cauda->cabeca) e
## empacota como WAV mono 16-bit em loop forward.
func _to_loop_stream(samples: PackedFloat32Array,
		target_peak: float) -> AudioStreamWAV:
	var frames: int = samples.size()
	var fade: int = int(0.25 * float(MIX_RATE))
	for i: int in fade:
		var w: float = float(i) / float(fade)
		samples[i] = samples[i] * w + samples[frames - fade + i] * (1.0 - w)
	var peak: float = 0.0
	for sample: float in samples:
		peak = maxf(peak, absf(sample))
	var gain: float = target_peak / maxf(peak, 0.0001)
	var data: PackedByteArray = PackedByteArray()
	data.resize(frames * 2)
	for i: int in frames:
		var value: int = int(clampf(samples[i] * gain, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, value)
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frames
	return stream
