class_name AudioMix
extends Node
## The sounds that come from nowhere in the world: the ones of the screens, the
## ambience and the music. Both layers are made here once, when the game opens, and
## play without a cut from the menu to the arena.
##
## Tree: AudioManager > AudioMix (Node)
##       |- UiPlayer0..UiPlayer3 (AudioStreamPlayer, bus UI)
##       '- AmbienceLoop (bus Ambience), MusicLoop (bus Music)

const MIX_RATE: int = 22050
const UI_POOL_SIZE: int = 4
const MUSIC_FADE_SEC: float = 1.5
## What the storm does to both, once it is here. The distortion of the Ambience bus has the mode
## that gets louder by itself as it is driven, where others get quieter, and this comes on top.
const STORM_RISE_DB: float = 6.0
const STORM_HUM_PITCH: float = 1.5
const STORM_DRIVE: float = 0.7
const STORM_MUSIC_PITCH: float = 0.8

## From 0, calm, to 1, flying at full speed: the music rises with it, never on top.
var excitement: float = 0.0
## Where the music stops, and only the ambience and the sounds of the world go on.
var has_music: bool = true

## How near the Arcane Storm is, from 0 to 1.
var storm: float = 0.0

var _ui_pool: Array[AudioStreamPlayer] = []
var _next_ui: int = 0
var _ambience: AudioStreamPlayer = null
var _music: AudioStreamPlayer = null
## Follows excitement a little behind, so that leaving an arena in flight is no jump.
var _shown_excitement: float = 0.0
var _shown_storm: float = 0.0
var _fade: float = 0.0
var _music_left: float = 1.0
var _distortion: AudioEffectDistortion = null


func _ready() -> void:
	for i: int in UI_POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "UiPlayer%d" % i
		player.bus = &"UI"
		add_child(player)
		_ui_pool.append(player)
	_ambience = _make_bed_player("AmbienceLoop", &"Ambience", _render_ambience())
	_music = _make_bed_player("MusicLoop", &"Music", _render_music())
	_ambience.play()
	_music.play()
	_distortion = AudioServer.get_bus_effect(AudioServer.get_bus_index(&"Ambience"), 0) as AudioEffectDistortion


func _make_bed_player(player_name: String, bus: StringName,
		stream: AudioStreamWAV) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = player_name
	player.bus = bus
	player.stream = stream
	player.volume_db = -60.0
	add_child(player)
	return player


func get_music() -> AudioStream:
	return _music.stream


func play_ui(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var player: AudioStreamPlayer = _ui_pool[_next_ui]
	_next_ui = (_next_ui + 1) % _ui_pool.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func _process(delta: float) -> void:
	_fade = minf(_fade + delta * 0.35, 1.0)
	_shown_excitement = move_toward(_shown_excitement, maxf(excitement, storm), delta * 2.0)
	_shown_storm = move_toward(_shown_storm, storm, delta / MUSIC_FADE_SEC)
	var fade_db: float = linear_to_db(maxf(_fade, 0.001))
	_ambience.volume_db = -27.0 + 3.0 * _shown_excitement + fade_db
	_ambience.pitch_scale = lerpf(1.0, STORM_HUM_PITCH, _shown_storm)
	_distortion.drive = STORM_DRIVE * _shown_storm
	_distortion.post_gain = STORM_RISE_DB * _shown_storm - _distortion.pre_gain
	_music_left = move_toward(_music_left, 1.0 if has_music else 0.0, delta / MUSIC_FADE_SEC)
	_music.volume_db = -24.0 + 6.0 * _shown_excitement + fade_db + linear_to_db(maxf(_music_left, 0.001))
	_music.pitch_scale = (1.0 + 0.03 * _shown_excitement) * lerpf(1.0, STORM_MUSIC_PITCH, _shown_storm)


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
