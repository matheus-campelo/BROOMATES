class_name SpokenVoice
extends Node
## Somebody at the microphone of a game with no sound card, as in the CI: a recorded
## sentence takes the place of AudioServer.get_input_frames, and from there on it goes
## through the real two-voip. Said over and over, it has no pause that would end it.

const SAMPLE: String = "res://tests/voice_sample.wav"
const CHUNK_USEC: int = VoiceMicrophone.FRAME_MSEC * 1000
## With open speakers the microphone hears them this much later and quieter.
const ECHO_SEC: float = 0.1
const ECHO_GAIN: float = 0.5
## The automatic gain of a new microphone brings its first sentences down by 8 dB. That
## took two sentences in most of 320 microphones, and five in the slowest.
const SETTLING_SENTENCES: int = 10

## Always from the first word, so that every run hears the same sentence.
var speaking: bool = false:
	set(on):
		speaking = on
		_first_chunk = _chunks
var plugged: bool = true

var _microphone: VoiceMicrophone
var _speech: PackedByteArray = []
var _begun_usec: int = Time.get_ticks_usec()
var _chunks: int = 0
var _first_chunk: int = 0
## What the open speakers play, or null with headphones.
var _speakers: AudioEffectCapture = null
## The last of what the speakers played, as long as the echo takes and one chunk more.
var _played: PackedVector2Array = []


func _init(microphone: VoiceMicrophone) -> void:
	_microphone = microphone
	_speech = AudioStreamWAV.load_from_file(SAMPLE).data
	process_priority = -1  # before two-voip looks for a gap in the sound


func _ready() -> void:
	_settle_the_gain()


## All at once, because at the pace of a voice it would take 17 s. Waiting for two as loud
## would not do: the slowest gains stay up for three sentences before they come down.
func _settle_the_gain() -> void:
	var silence: PackedVector2Array = []
	silence.resize(_microphone._mic.audio_chunk_size)
	var said: Array[PackedVector2Array] = sentence()
	for time: int in SETTLING_SENTENCES:
		for chunk: PackedVector2Array in said:
			_microphone._mic.conditioner.condition(chunk, silence)


## From here on the microphone also hears what this game plays.
func open_speakers() -> void:
	_played.resize(_microphone._mic.audio_chunk_size + int(ECHO_SEC * AudioServer.get_mix_rate()))
	_speakers = AudioEffectCapture.new()
	AudioServer.add_bus_effect(0, _speakers)


func _process(_delta: float) -> void:
	_microphone._is_open = _microphone._is_wanted  # the real device never opens here
	while _begun_usec + (_chunks + 1) * CHUNK_USEC <= Time.get_ticks_usec():
		if plugged and _microphone._is_open:
			_hand_over(_begun_usec + _chunks * CHUNK_USEC)
		_chunks += 1


## What TwoVoipMic._process does with each 20 ms it reads from the device.
func _hand_over(first_frame_usec: int) -> void:
	var mic: VoiceMicrophone.TwoVoipMic = _microphone._mic
	var raw: PackedVector2Array = []
	raw.resize(mic.audio_chunk_size)
	if speaking:
		_say(_chunks - _first_chunk, raw)
	if _speakers != null:
		_played.append_array(_next(_speakers, raw.size()))
		_played = _played.slice(-raw.size() - int(ECHO_SEC * AudioServer.get_mix_rate()))
		for frame: int in raw.size():
			raw[frame] += _played[frame] * ECHO_GAIN
	var reference: PackedVector2Array = []
	if mic.echo_cancel_enabled:
		reference = _next(mic.mastercapture, raw.size())
	var chunk: PackedVector2Array = mic.conditioner.condition(raw, reference)
	mic.predicted_first_frame_time = first_frame_usec
	mic.store_conditioned_chunk(chunk, first_frame_usec)
	mic.processvox(mic.conditioner.get_rms() if mic.rootmeansquaremaxmeasurement
			else mic.conditioner.get_peak(), 0.0, chunk)
	if mic.currentlytalking:
		mic.processopuschunk(0)


## The sentence from beginning to end, in the 20 ms chunks of the device.
func sentence() -> Array[PackedVector2Array]:
	var chunks: Array[PackedVector2Array] = []
	chunks.resize(_speech.size() / _microphone._mic.audio_chunk_size)
	for chunk: int in chunks.size():
		chunks[chunk].resize(_microphone._mic.audio_chunk_size)
		_say(chunk, chunks[chunk])
	return chunks


func _say(chunk: int, raw: PackedVector2Array) -> void:
	for frame: int in raw.size():
		# The recording has half the samples per second of the device.
		var sample: int = (chunk * raw.size() + frame) / 2 * 2 % _speech.size()
		raw[frame] = Vector2.ONE * _speech.decode_s16(sample) / 32768.0


func _next(capture: AudioEffectCapture, frames: int) -> PackedVector2Array:
	return capture.get_buffer(mini(capture.get_frames_available(), frames))
